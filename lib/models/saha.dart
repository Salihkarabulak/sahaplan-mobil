/// Bir hali saha. Django projesindeki `Saha` modelinin sade hali.
class Saha {
  final int? id;
  final String ad;
  final bool kapaliMi; // true: Kapali saha, false: Acik saha
  final String zemin;
  final double saatlikUcret;
  final int acilisSaati; // 0-23
  final int kapanisSaati; // 1-24
  final bool aktifMi;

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

  String get turAdi => kapaliMi ? 'Kapalı Saha' : 'Açık Saha';

  /// Sahada rezervasyon yapilabilecek baslangic saatleri (orn. 9, 10, ... 22).
  List<int> get saatler =>
      [for (var s = acilisSaati; s < kapanisSaati; s++) s];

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
