import '../utils/tarih.dart';

/// Rezervasyon durumlari. Django projesindeki secenekler ile ayni.
enum RezervasyonDurumu {
  beklemede('BEKLEMEDE', 'Beklemede'),
  onaylandi('ONAYLANDI', 'Onaylandı'),
  reddedildi('REDDEDILDI', 'Reddedildi'),
  iptal('IPTAL', 'İptal Edildi');

  const RezervasyonDurumu(this.kod, this.etiket);
  final String kod; // veritabaninda tutulan deger
  final String etiket; // ekranda gosterilen deger

  static RezervasyonDurumu kodaGore(String kod) =>
      values.firstWhere((d) => d.kod == kod);
}

class Rezervasyon {
  final int? id;
  final int sahaId;
  final String tarih; // yyyy-MM-dd, sahanin acildigi gun
  final int saat; // baslangic saati; 24 ve uzeri ertesi gune ait
  final String adSoyad;
  final String telefon;
  final String takipKodu;
  final RezervasyonDurumu durum;

  /// Listelerde gostermek icin; veritabaninda saha tablosundan gelir.
  final String? sahaAdi;

  const Rezervasyon({
    this.id,
    required this.sahaId,
    required this.tarih,
    required this.saat,
    required this.adSoyad,
    required this.telefon,
    required this.takipKodu,
    this.durum = RezervasyonDurumu.beklemede,
    this.sahaAdi,
  });

  /// Ekranda gosterilen gercek tarih ve saat: 23.12.2026 · 01:00 - 02:00
  String get zamanMetni => '${tarihGoster(tarih, saat)} · ${saatAraligiGoster(saat)}';

  /// Mac saati tamamen bitti mi?
  bool get bittiMi => !baslangicAni(tarih, saat + 1).isAfter(DateTime.now());

  Map<String, Object?> toMap() => {
        'id': id,
        'saha_id': sahaId,
        'tarih': tarih,
        'saat': saat,
        'ad_soyad': adSoyad,
        'telefon': telefon,
        'takip_kodu': takipKodu,
        'durum': durum.kod,
      };

  factory Rezervasyon.fromMap(Map<String, Object?> m) => Rezervasyon(
        id: m['id'] as int,
        sahaId: m['saha_id'] as int,
        tarih: m['tarih'] as String,
        saat: m['saat'] as int,
        adSoyad: m['ad_soyad'] as String,
        telefon: m['telefon'] as String,
        takipKodu: m['takip_kodu'] as String,
        durum: RezervasyonDurumu.kodaGore(m['durum'] as String),
        sahaAdi: m['saha_adi'] as String?,
      );
}

/// Django'daki RegexValidator ile ayni kural: 5xxxxxxxxx veya 05xxxxxxxxx.
final telefonRegex = RegExp(r'^0?5\d{9}$');
