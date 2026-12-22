import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../models/rezervasyon.dart';
import '../models/saha.dart';

/// Ayni saate aktif (beklemede/onayli) baska bir rezervasyon varsa firlatilir.
class SaatDoluHatasi implements Exception {
  @override
  String toString() => 'Bu saat az önce başkası tarafından alındı.';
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

/// Uygulamanin tum veritabani islemleri (SQLite).
class Veritabani {
  Veritabani._(this._db);
  final Database _db;

  /// [yol] verilmezse cihazdaki varsayilan konuma `sahaplan.db` acilir.
  /// Testlerde `inMemoryDatabasePath` verilir.
  static Future<Veritabani> ac({String? yol, bool ornekVeri = true}) async {
    final dbYolu = yol ?? 'sahaplan.db';
    final db = await openDatabase(
      dbYolu,
      version: 2,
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
          CREATE TABLE rezervasyon (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            saha_id INTEGER NOT NULL REFERENCES saha(id) ON DELETE CASCADE,
            tarih TEXT NOT NULL,
            saat INTEGER NOT NULL,
            ad_soyad TEXT NOT NULL,
            telefon TEXT NOT NULL,
            takip_kodu TEXT NOT NULL UNIQUE,
            durum TEXT NOT NULL,
            olusturulma TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
          )''');
        // Django'daki 'benzersiz_aktif_rezervasyon' kisitinin karsiligi:
        // reddedilen/iptal edilen saatler tekrar alinabilir.
        await db.execute('''
          CREATE UNIQUE INDEX benzersiz_aktif_rezervasyon
          ON rezervasyon(saha_id, tarih, saat)
          WHERE durum IN ('BEKLEMEDE', 'ONAYLANDI')''');

        if (ornekVeri) {
          for (final s in const [
            Saha(ad: 'Yıldız Halı Saha', saatlikUcret: 1200, zemin: 'Suni Çim'),
            Saha(ad: 'Merkez Spor Tesisi', saatlikUcret: 1500, acilisSaati: 10, kapanisSaati: 24),
            Saha(ad: 'Sahil Açık Saha', kapaliMi: false, saatlikUcret: 900, acilisSaati: 8, kapanisSaati: 22),
          ]) {
            await db.insert('saha', s.toMap()..remove('id'));
          }
        }
      },
      onUpgrade: (db, eskiSurum, _) async {
        if (eskiSurum < 2) await _turkceHarfleriDuzelt(db);
      },
    );
    return Veritabani._(db);
  }

  /// Surum 1'deki ornek veriler Turkce harfsiz kaydedilmisti. Yeni ad zaten
  /// kullaniliyorsa (UNIQUE) o satira dokunulmaz.
  static Future<void> _turkceHarfleriDuzelt(Database db) async {
    const adlar = {
      'Yildiz Hali Saha': 'Yıldız Halı Saha',
      'Sahil Acik Saha': 'Sahil Açık Saha',
    };
    for (final MapEntry(key: eski, value: yeni) in adlar.entries) {
      await db.update('saha', {'ad': yeni},
          where: 'ad = ?',
          whereArgs: [eski],
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await db.update('saha', {'zemin': 'Suni Çim'},
        where: 'zemin = ?', whereArgs: ['Suni Cim']);
  }

  Future<void> kapat() => _db.close();

  // ---------------- Saha ----------------

  Future<List<Saha>> sahalar({bool sadeceAktif = true}) async {
    final satirlar = await _db.query(
      'saha',
      where: sadeceAktif ? 'aktif_mi = 1' : null,
      orderBy: 'ad',
    );
    return satirlar.map(Saha.fromMap).toList();
  }

  Future<int> sahaEkle(Saha saha) =>
      _db.insert('saha', saha.toMap()..remove('id'));

  /// Saha bilgilerini gunceller. Bitmemis aktif rezervasyonlardan biri yeni
  /// saatlerin disinda kaliyorsa [SaatDisiRezervasyonHatasi] firlatir.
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
        await islem.update('saha', saha.toMap()..remove('id'),
            where: 'id = ?', whereArgs: [saha.id]);
      });

  Future<void> sahaAktiflikDegistir(int sahaId, bool aktif) => _db.update(
        'saha',
        {'aktif_mi': aktif ? 1 : 0},
        where: 'id = ?',
        whereArgs: [sahaId],
      );

  /// Sahaya ait, durumu ne olursa olsun tum rezervasyonlarin sayisi.
  Future<int> rezervasyonSayisi(int sahaId) async {
    final satirlar = await _db.rawQuery(
        'SELECT COUNT(*) AS adet FROM rezervasyon WHERE saha_id = ?', [sahaId]);
    return satirlar.first['adet'] as int;
  }

  /// Sahayi rezervasyonlariyla birlikte kalici olarak siler. SQLite'ta yabanci
  /// anahtarlar varsayilan kapali oldugu icin rezervasyonlar ayrica silinir.
  Future<void> sahaSil(int sahaId) => _db.transaction((islem) async {
        await islem.delete('rezervasyon', where: 'saha_id = ?', whereArgs: [sahaId]);
        await islem.delete('saha', where: 'id = ?', whereArgs: [sahaId]);
      });

  // ---------------- Rezervasyon ----------------

  /// Verilen gun icin dolu (beklemede veya onayli) saatler.
  Future<Set<int>> doluSaatler(int sahaId, String tarih) async {
    final satirlar = await _db.query(
      'rezervasyon',
      columns: ['saat'],
      where: "saha_id = ? AND tarih = ? AND durum IN ('BEKLEMEDE', 'ONAYLANDI')",
      whereArgs: [sahaId, tarih],
    );
    return {for (final s in satirlar) s['saat'] as int};
  }

  /// Yeni rezervasyon talebi olusturur ve takip kodunu dondurur.
  Future<Rezervasyon> rezervasyonOlustur({
    required int sahaId,
    required String tarih,
    required int saat,
    required String adSoyad,
    required String telefon,
  }) async {
    final rez = Rezervasyon(
      sahaId: sahaId,
      tarih: tarih,
      saat: saat,
      adSoyad: adSoyad.trim(),
      telefon: telefon.trim(),
      takipKodu: _takipKoduUret(),
    );
    try {
      final id = await _db.insert('rezervasyon', rez.toMap()..remove('id'));
      return Rezervasyon.fromMap({...rez.toMap(), 'id': id});
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw SaatDoluHatasi();
      rethrow;
    }
  }

  /// Yonetici icin rezervasyonlar; [durum] verilirse filtrelenir.
  Future<List<Rezervasyon>> rezervasyonlar({RezervasyonDurumu? durum}) async {
    final satirlar = await _db.rawQuery('''
      SELECT r.*, s.ad AS saha_adi
      FROM rezervasyon r JOIN saha s ON s.id = r.saha_id
      ${durum != null ? 'WHERE r.durum = ?' : ''}
      ORDER BY r.tarih, r.saat''', durum != null ? [durum.kod] : []);
    return satirlar.map(Rezervasyon.fromMap).toList();
  }

  Future<void> durumGuncelle(int rezervasyonId, RezervasyonDurumu yeni) =>
      _db.update(
        'rezervasyon',
        {'durum': yeni.kod},
        where: 'id = ?',
        whereArgs: [rezervasyonId],
      );

  /// Django'daki gibi: TKP-XXXXXX
  static String _takipKoduUret() {
    const harfler = '0123456789ABCDEF';
    final r = Random.secure();
    return 'TKP-${List.generate(6, (_) => harfler[r.nextInt(16)]).join()}';
  }
}
