import 'veritabani_kaydi.dart';

/// Bir hali saha kaydi.
/// Django projesindeki `Saha` modelinin sade halidir.
class Saha extends VeritabaniKaydi {
  @override
  final int? id; // Yeni kayitta null; veritabani ekledikten sonra dolar.
  final String ad;
  final bool kapaliMi; // true: kapali saha, false: acik saha
  final String zemin;
  final double saatlikUcret;
  final int acilisSaati; // 0-23
  final int kapanisSaati; // 1-24; acilistan kucukse ertesi gun kapanir
  final bool aktifMi; // false ise musteri listesinde gorunmez

  const Saha({
    this.id,
    required this.ad,
    this.kapaliMi = true,
    this.zemin = 'Suni Çim',
    required this.saatlikUcret,
    this.acilisSaati = 9,
    this.kapanisSaati = 23,
    this.aktifMi = true,
  });

  /// Ekranda gosterilen saha turu.
  String get turAdi => kapaliMi ? 'Kapalı Saha' : 'Açık Saha';

  /// Gece yarisini gecip ertesi gun mu kapaniyor? Ornek: 10:00 - 02:00.
  bool get ertesiGunKapanir => kapanisSaati < acilisSaati;

  /// Sahada rezervasyon yapilabilecek baslangic saatleri. Ornek: 9, 10, ... 22.
  /// Gece yarisindan sonrasi 24, 25... diye devam eder: 25 = ertesi gun 01:00.
  List<int> get saatler {
    final bitis = ertesiGunKapanir ? kapanisSaati + 24 : kapanisSaati;
    return [for (var s = acilisSaati; s < bitis; s++) s];
  }

  /// Nesneyi SQLite satirina cevirir. Mantiksal alanlar 0/1 olarak yazilir.
  @override
  Map<String, Object?> toMap() => {
    'id': id,
    'ad': ad,
    'kapali_mi': kapaliMi ? 1 : 0,
    'zemin': zemin,
    'saatlik_ucret': saatlikUcret,
    'acilis_saati': acilisSaati,
    'kapanis_saati': kapanisSaati,
    'aktif_mi': aktifMi ? 1 : 0,
  };

  /// SQLite satirindan [Saha] nesnesi uretir.
  factory Saha.fromMap(Map<String, Object?> m) => Saha(
    id: m['id'] as int,
    ad: m['ad'] as String,
    kapaliMi: m['kapali_mi'] == 1,
    zemin: m['zemin'] as String,
    saatlikUcret: (m['saatlik_ucret'] as num).toDouble(),
    acilisSaati: m['acilis_saati'] as int,
    kapanisSaati: m['kapanis_saati'] as int,
    aktifMi: m['aktif_mi'] == 1,
  );
}
