import 'package:sqflite/sqflite.dart';

import '../models/kullanici.dart';
import '../models/rezervasyon.dart';
import '../models/saha.dart';

/// Demo yonetici hesabi. Sifre yerel demo icin duz metindir.
const yoneticiKullaniciAdi = 'admin';
const yoneticiSifre = '1234';

/// Ayni saate aktif (beklemede veya onayli) baska bir rezervasyon varsa firlatilir.
class SaatDoluHatasi implements Exception {
  @override
  String toString() => 'Bu saat az önce başkası tarafından alındı.';
}

/// Ayni kullanici adi ikinci kez kaydedilmek istenirse firlatilir.
class KullaniciAdiAlinmisHatasi implements Exception {
  @override
  String toString() => 'Bu kullanıcı adı zaten alınmış.';
}

/// Saha saatleri degisince acikta kalacak aktif rezervasyon varsa firlatilir.
class SaatDisiRezervasyonHatasi implements Exception {
  const SaatDisiRezervasyonHatasi(this.adet);
  final int adet;

  @override
  String toString() =>
      'Yeni saatlerin dışında kalan $adet aktif rezervasyon var. '
      'Önce onları reddedin veya iptal edin.';
}

/// Uygulamanin tum SQLite islemleri.
/// Ekranlar sorgu yazmaz; bu sinifin metotlarini cagirir.
class Veritabani {
  Veritabani._(this._db);
  final Database _db;

  /// Veritabanini acar. [yol] verilmezse cihazdaki `sahaplan.db` kullanilir.
  /// Testlerde [yol] olarak `inMemoryDatabasePath` verilir.
  /// Ilk kurulumda tablolar olusur; [ornekVeri] true ise 3 ornek saha eklenir.
  static Future<Veritabani> ac({String? yol, bool ornekVeri = true}) async {
    final dbYolu = yol ?? 'sahaplan.db';
    final db = await openDatabase(
      dbYolu,
      version: 4,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE saha (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ad TEXT NOT NULL UNIQUE,
            kapali_mi INTEGER NOT NULL,
            zemin TEXT NOT NULL,
            saatlik_ucret REAL NOT NULL,
            acilis_saati INTEGER NOT NULL,
            kapanis_saati INTEGER NOT NULL,
            aktif_mi INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE kullanici (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kullanici_adi TEXT NOT NULL UNIQUE,
            sifre TEXT NOT NULL,
            rol TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE rezervasyon (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            saha_id INTEGER NOT NULL REFERENCES saha(id) ON DELETE CASCADE,
            kullanici_id INTEGER REFERENCES kullanici(id),
            tarih TEXT NOT NULL,
            saat INTEGER NOT NULL,
            ad_soyad TEXT NOT NULL,
            telefon TEXT NOT NULL,
            durum TEXT NOT NULL,
            olusturulma TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
          )''');
        await _yoneticiyiHazirla(db);
        // Django'daki 'benzersiz_aktif_rezervasyon' kisitinin karsiligi:
        // reddedilen veya iptal edilen saatler tekrar alinabilir.
        await db.execute('''
          CREATE UNIQUE INDEX benzersiz_aktif_rezervasyon
          ON rezervasyon(saha_id, tarih, saat)
          WHERE durum IN ('BEKLEMEDE', 'ONAYLANDI')''');

        if (ornekVeri) {
          for (final s in const [
            Saha(ad: 'Yıldız Halı Saha', saatlikUcret: 1200, zemin: 'Suni Çim'),
            Saha(
              ad: 'Merkez Spor Tesisi',
              saatlikUcret: 1500,
              acilisSaati: 10,
              kapanisSaati: 24,
            ),
            Saha(
              ad: 'Sahil Açık Saha',
              kapaliMi: false,
              saatlikUcret: 900,
              acilisSaati: 8,
              kapanisSaati: 22,
            ),
          ]) {
            await db.insert('saha', s.toMap()..remove('id'));
          }
        }
      },
      onUpgrade: (db, eskiSurum, _) async {
        // Surum 1'den gelen kurulumlarda ornek saha adlari duzeltilir.
        if (eskiSurum < 2) await _turkceHarfleriDuzelt(db);
        // Surum 3: kullanici tablosu, yonetici hesabi ve rezervasyon baglantisi.
        if (eskiSurum < 3) await _kullaniciSemasinaGec(db);
        // Surum 4: takip kodu kalkar, rezervasyonlar korunur.
        if (eskiSurum < 4) await _takipKodunuKaldir(db);
      },
    );
    return Veritabani._(db);
  }

  /// Surum 1'deki ornek veriler Turkce harfsiz kaydedilmisti.
  /// Yeni ad zaten kullaniliyorsa (UNIQUE) o satira dokunulmaz.
  static Future<void> _turkceHarfleriDuzelt(Database db) async {
    const adlar = {
      'Yildiz Hali Saha': 'Yıldız Halı Saha',
      'Sahil Acik Saha': 'Sahil Açık Saha',
    };
    for (final MapEntry(key: eski, value: yeni) in adlar.entries) {
      await db.update(
        'saha',
        {'ad': yeni},
        where: 'ad = ?',
        whereArgs: [eski],
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await db.update(
      'saha',
      {'zemin': 'Suni Çim'},
      where: 'zemin = ?',
      whereArgs: ['Suni Cim'],
    );
  }

  /// Eski kurulumlara kullanici tablosunu ve rezervasyon baglantisini ekler.
  /// Tablo veya sutun zaten varsa tekrar olusturulmaz.
  static Future<void> _kullaniciSemasinaGec(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS kullanici (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kullanici_adi TEXT NOT NULL UNIQUE,
        sifre TEXT NOT NULL,
        rol TEXT NOT NULL
      )''');
    final sutunlar = await db.rawQuery('PRAGMA table_info(rezervasyon)');
    final kullaniciIdVar = sutunlar.any((s) => s['name'] == 'kullanici_id');
    if (!kullaniciIdVar) {
      await db.execute(
        'ALTER TABLE rezervasyon ADD COLUMN kullanici_id INTEGER REFERENCES kullanici(id)',
      );
    }
    await _yoneticiyiHazirla(db);
  }

  /// Eski kurulumdaki takip kodu sutununu kaldirir.
  /// SQLite sutunu her cihazda dogrudan silemeyebilir; tablo yeniden kurulur.
  static Future<void> _takipKodunuKaldir(Database db) async {
    final sutunlar = await db.rawQuery('PRAGMA table_info(rezervasyon)');
    final kodVar = sutunlar.any((s) => s['name'] == 'takip_kodu');
    if (!kodVar) return;

    await db.execute('''
      CREATE TABLE rezervasyon_yeni (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        saha_id INTEGER NOT NULL REFERENCES saha(id) ON DELETE CASCADE,
        kullanici_id INTEGER REFERENCES kullanici(id),
        tarih TEXT NOT NULL,
        saat INTEGER NOT NULL,
        ad_soyad TEXT NOT NULL,
        telefon TEXT NOT NULL,
        durum TEXT NOT NULL,
        olusturulma TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      )''');
    await db.execute('''
      INSERT INTO rezervasyon_yeni
        (id, saha_id, kullanici_id, tarih, saat, ad_soyad, telefon, durum, olusturulma)
      SELECT id, saha_id, kullanici_id, tarih, saat, ad_soyad, telefon, durum, olusturulma
      FROM rezervasyon''');
    await db.execute('DROP TABLE rezervasyon');
    await db.execute('ALTER TABLE rezervasyon_yeni RENAME TO rezervasyon');
    // Tablo silinince benzersiz saat indeksi de gider; yeniden kurulur.
    await db.execute('''
      CREATE UNIQUE INDEX benzersiz_aktif_rezervasyon
      ON rezervasyon(saha_id, tarih, saat)
      WHERE durum IN ('BEKLEMEDE', 'ONAYLANDI')''');
  }

  /// Ilk kurulumda veya yukseltmede demo yoneticisini ekler.
  static Future<void> _yoneticiyiHazirla(Database db) async {
    final mevcut = await db.query(
      'kullanici',
      where: 'kullanici_adi = ?',
      whereArgs: [yoneticiKullaniciAdi],
    );
    if (mevcut.isEmpty) {
      await db.insert(
        'kullanici',
        const Yonetici(
          kullaniciAdi: yoneticiKullaniciAdi,
          sifre: yoneticiSifre,
        ).toMap()..remove('id'),
      );
    }
  }

  /// Acik baglantiyi kapatir. Testlerin sonunda cagrilir.
  Future<void> kapat() => _db.close();

  // ---------------- Kullanici ----------------

  /// Kullanici adi ve sifre eslesirse hesabi dondurur. Eslesmezse null.
  /// Donen nesne role gore [Musteri] veya [Yonetici] olur.
  Future<Kullanici?> girisYap(String kullaniciAdi, String sifre) async {
    final satirlar = await _db.query(
      'kullanici',
      where: 'kullanici_adi = ? AND sifre = ?',
      whereArgs: [kullaniciAdi.trim(), sifre],
    );
    if (satirlar.isEmpty) return null;
    return Kullanici.fromMap(satirlar.first);
  }

  /// Yeni musteri kaydeder. Kayit ekrani yonetici hesabi olusturmaz.
  /// Ayni kullanici adi varsa [KullaniciAdiAlinmisHatasi] firlatir.
  Future<Musteri> musteriKaydet({
    required String kullaniciAdi,
    required String sifre,
  }) async {
    final musteri = Musteri(kullaniciAdi: kullaniciAdi.trim(), sifre: sifre);
    try {
      final id = await _db.insert('kullanici', musteri.toMap()..remove('id'));
      return Musteri(
        id: id,
        kullaniciAdi: musteri.kullaniciAdi,
        sifre: musteri.sifre,
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw KullaniciAdiAlinmisHatasi();
      rethrow;
    }
  }

  /// Kimlige gore hesabi getirir. Kayit yoksa null.
  Future<Kullanici?> kullaniciGetir(int id) async {
    final satirlar = await _db.query(
      'kullanici',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (satirlar.isEmpty) return null;
    return Kullanici.fromMap(satirlar.first);
  }

  // ---------------- Saha ----------------

  /// Sahalari ada gore dondurur.
  /// [sadeceAktif] true ise musteri listesi, false ise yonetici listesi gelir.
  Future<List<Saha>> sahalar({bool sadeceAktif = true}) async {
    final satirlar = await _db.query(
      'saha',
      where: sadeceAktif ? 'aktif_mi = 1' : null,
      orderBy: 'ad',
    );
    return satirlar.map(Saha.fromMap).toList();
  }

  /// Yeni saha ekler ve olusan kimligi dondurur. Ayni ad ikinci kez eklenemez.
  Future<int> sahaEkle(Saha saha) =>
      _db.insert('saha', saha.toMap()..remove('id'));

  /// Saha bilgilerini gunceller.
  /// Bitmemis aktif rezervasyonlardan biri yeni saatlerin disinda kaliyorsa
  /// [SaatDisiRezervasyonHatasi] firlatir ve kayit degismez.
  Future<void> sahaGuncelle(Saha saha) => _db.transaction((islem) async {
    final satirlar = await islem.query(
      'rezervasyon',
      where: "saha_id = ? AND durum IN ('BEKLEMEDE', 'ONAYLANDI')",
      whereArgs: [saha.id],
    );
    final saatler = saha.saatler.toSet();
    final disarida = satirlar
        .map(Rezervasyon.fromMap)
        .where((r) => !r.bittiMi && !saatler.contains(r.saat))
        .length;
    if (disarida > 0) throw SaatDisiRezervasyonHatasi(disarida);
    await islem.update(
      'saha',
      saha.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [saha.id],
    );
  });

  /// Sahayi musteri listesinde gosterir veya gizler. Kayit silinmez.
  Future<void> sahaAktiflikDegistir(int sahaId, bool aktif) => _db.update(
    'saha',
    {'aktif_mi': aktif ? 1 : 0},
    where: 'id = ?',
    whereArgs: [sahaId],
  );

  /// Sahaya ait, durumu ne olursa olsun tum rezervasyonlarin sayisi.
  /// Silme onayinda kullaniciya kac kaydin gidecegini soylemek icin kullanilir.
  Future<int> rezervasyonSayisi(int sahaId) async {
    final satirlar = await _db.rawQuery(
      'SELECT COUNT(*) AS adet FROM rezervasyon WHERE saha_id = ?',
      [sahaId],
    );
    return satirlar.first['adet'] as int;
  }

  /// Sahayi rezervasyonlariyla birlikte kalici olarak siler.
  /// SQLite'ta yabanci anahtarlar varsayilan olarak kapali oldugu icin
  /// rezervasyonlar ayrica silinir. Iki silme tek islemde yapilir.
  Future<void> sahaSil(int sahaId) => _db.transaction((islem) async {
    await islem.delete(
      'rezervasyon',
      where: 'saha_id = ?',
      whereArgs: [sahaId],
    );
    await islem.delete('saha', where: 'id = ?', whereArgs: [sahaId]);
  });

  // ---------------- Rezervasyon ----------------

  /// Verilen gun icin dolu saatler. Yalnizca beklemede ve onayli kayitlar dolu sayilir.
  Future<Set<int>> doluSaatler(int sahaId, String tarih) async {
    final satirlar = await _db.query(
      'rezervasyon',
      columns: ['saat'],
      where:
          "saha_id = ? AND tarih = ? AND durum IN ('BEKLEMEDE', 'ONAYLANDI')",
      whereArgs: [sahaId, tarih],
    );
    return {for (final s in satirlar) s['saat'] as int};
  }

  /// Yeni rezervasyon talebi olusturur.
  /// [kullaniciId] formdan gelir; talep bu musteri hesabina baglanir.
  /// Ayni saate aktif kayit varsa benzersiz indeks [SaatDoluHatasi] uretir.
  Future<Rezervasyon> rezervasyonOlustur({
    required int sahaId,
    required String tarih,
    required int saat,
    required String adSoyad,
    required String telefon,
    int? kullaniciId,
  }) async {
    final rez = Rezervasyon(
      sahaId: sahaId,
      kullaniciId: kullaniciId,
      tarih: tarih,
      saat: saat,
      adSoyad: adSoyad.trim(),
      telefon: telefon.trim(),
    );
    try {
      final id = await _db.insert('rezervasyon', rez.toMap()..remove('id'));
      return Rezervasyon.fromMap({...rez.toMap(), 'id': id});
    } on DatabaseException catch (e) {
      // Iki kisi ayni anda ayni saati secerse ikinci kayit indekse takilir.
      if (e.isUniqueConstraintError()) throw SaatDoluHatasi();
      rethrow;
    }
  }

  /// Yonetici icin rezervasyonlar. [durum] verilirse yalnizca o durum gelir.
  /// Saha adi JOIN ile eklenir; listede ayri sorgu gerekmez.
  Future<List<Rezervasyon>> rezervasyonlar({RezervasyonDurumu? durum}) async {
    final satirlar = await _db.rawQuery('''
      SELECT r.*, s.ad AS saha_adi
      FROM rezervasyon r JOIN saha s ON s.id = r.saha_id
      ${durum != null ? 'WHERE r.durum = ?' : ''}
      ORDER BY r.tarih, r.saat''', durum != null ? [durum.kod] : []);
    return satirlar.map(Rezervasyon.fromMap).toList();
  }

  /// Bir musterinin kendi rezervasyonlari. Rezervasyonlarim bu sorguyu kullanir.
  Future<List<Rezervasyon>> kullaniciRezervasyonlari(int kullaniciId) async {
    final satirlar = await _db.rawQuery(
      '''
      SELECT r.*, s.ad AS saha_adi
      FROM rezervasyon r JOIN saha s ON s.id = r.saha_id
      WHERE r.kullanici_id = ?
      ORDER BY r.tarih, r.saat''',
      [kullaniciId],
    );
    return satirlar.map(Rezervasyon.fromMap).toList();
  }

  /// Musteri yalnizca kendi bekleyen veya onayli kaydini iptal edebilir.
  /// Baska hesabin kaydi degismez. Saatin bitip bitmedigini ekran kontrol eder.
  Future<void> musteriIptal(int rezervasyonId, int kullaniciId) async {
    final adet = await _db.update(
      'rezervasyon',
      {'durum': RezervasyonDurumu.iptal.kod},
      where:
          "id = ? AND kullanici_id = ? AND durum IN ('BEKLEMEDE', 'ONAYLANDI')",
      whereArgs: [rezervasyonId, kullaniciId],
    );
    if (adet == 0) {
      throw StateError('Bu rezervasyon iptal edilemez.');
    }
  }

  /// Rezervasyonun durumunu degistirir: onay, red veya iptal.
  Future<void> durumGuncelle(int rezervasyonId, RezervasyonDurumu yeni) =>
      _db.update(
        'rezervasyon',
        {'durum': yeni.kod},
        where: 'id = ?',
        whereArgs: [rezervasyonId],
      );
}
