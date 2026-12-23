import '../utils/tarih.dart';
import 'veritabani_kaydi.dart';

/// Rezervasyonun yasam dongusu.
/// Django projesindeki seceneklerle aynidir. Ayri sinif yerine enum kullanilir.
enum RezervasyonDurumu {
  beklemede('BEKLEMEDE', 'Beklemede'),
  onaylandi('ONAYLANDI', 'Onaylandı'),
  reddedildi('REDDEDILDI', 'Reddedildi'),
  iptal('IPTAL', 'İptal Edildi');

  const RezervasyonDurumu(this.kod, this.etiket);
  final String kod; // Veritabaninda tutulan deger
  final String etiket; // Ekranda gosterilen deger

  /// Veritabanindaki metni enum degerine cevirir.
  static RezervasyonDurumu kodaGore(String kod) =>
      values.firstWhere((d) => d.kod == kod);
}

/// Bir saha, gun ve saat icin alinmis rezervasyon talebi.
class Rezervasyon extends VeritabaniKaydi {
  @override
  final int? id;
  final int sahaId;

  /// Talebi acan musteri. Yeni kayitta doludur; eski kayitta bos kalabilir.
  final int? kullaniciId;
  final String tarih; // yyyy-MM-dd, sahanin acildigi gun
  final int saat; // Baslangic saati; 24 ve uzeri ertesi gune aittir
  final String adSoyad;
  final String telefon;
  final RezervasyonDurumu durum;

  /// Listelerde gostermek icin kullanilir; veritabaninda saha tablosundan gelir.
  final String? sahaAdi;

  const Rezervasyon({
    this.id,
    required this.sahaId,
    this.kullaniciId,
    required this.tarih,
    required this.saat,
    required this.adSoyad,
    required this.telefon,
    this.durum = RezervasyonDurumu.beklemede,
    this.sahaAdi,
  });

  /// Ekranda gosterilen gercek tarih ve saat. Ornek: 23.12.2026 · 01:00 - 02:00
  String get zamanMetni =>
      '${tarihGoster(tarih, saat)} · ${saatAraligiGoster(saat)}';

  /// Mac saati tamamen bitti mi? Biten kayit iptal edilemez.
  bool get bittiMi => !baslangicAni(tarih, saat + 1).isAfter(DateTime.now());

  /// Nesneyi SQLite satirina cevirir. Durum, enum kodu olarak yazilir.
  @override
  Map<String, Object?> toMap() => {
    'id': id,
    'saha_id': sahaId,
    'kullanici_id': kullaniciId,
    'tarih': tarih,
    'saat': saat,
    'ad_soyad': adSoyad,
    'telefon': telefon,
    'durum': durum.kod,
  };

  /// SQLite satirindan [Rezervasyon] nesnesi uretir.
  /// [saha_adi] yalnizca JOIN sorgusunda gelir; yoksa null kalir.
  factory Rezervasyon.fromMap(Map<String, Object?> m) => Rezervasyon(
    id: m['id'] as int,
    sahaId: m['saha_id'] as int,
    kullaniciId: m['kullanici_id'] as int?,
    tarih: m['tarih'] as String,
    saat: m['saat'] as int,
    adSoyad: m['ad_soyad'] as String,
    telefon: m['telefon'] as String,
    durum: RezervasyonDurumu.kodaGore(m['durum'] as String),
    sahaAdi: m['saha_adi'] as String?,
  );
}

/// Django'daki RegexValidator ile ayni kural: 5xxxxxxxxx veya 05xxxxxxxxx.
final telefonRegex = RegExp(r'^0?5\d{9}$');
