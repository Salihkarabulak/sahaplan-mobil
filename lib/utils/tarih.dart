// Tarih ve saatlerin hem veritabani hem ekran bicimini bu dosya belirler.
// Gece yarisindan sonraki saatler 24, 25 diye saklanir; gosterimde 00, 01 olur.

const _gunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

/// Tek haneli sayinin onune 0 koyar. Ornek: 9 -> 09
String _iki(int n) => n.toString().padLeft(2, '0');

/// Veritabaninda tutulan gun anahtari. Ornek: 2026-12-21
String tarihAnahtari(DateTime d) => '${d.year}-${_iki(d.month)}-${_iki(d.day)}';

/// Rezervasyonun gercek baslangic ani.
/// [saat] 24 ve uzeriyse DateTime bunu ertesi gune tasir.
DateTime baslangicAni(String anahtar, int saat) {
  final [yil, ay, gun] = anahtar.split('-').map(int.parse).toList();
  return DateTime(yil, ay, gun, saat);
}

/// Ekranda gosterilen gercek takvim gunu. Ornek: 21.12.2026
/// Gece 01:00 rezervasyonu, acilis gununun ertesi olarak yazilir.
String tarihGoster(String anahtar, int saat) {
  final d = baslangicAni(anahtar, saat);
  return '${_iki(d.day)}.${_iki(d.month)}.${d.year}';
}

/// 9 -> 09:00, 25 -> 01:00
String saatGoster(int saat) => '${_iki(saat % 24)}:00';

/// 25 -> 01:00 - 02:00
String saatAraligiGoster(int saat) =>
    '${saatGoster(saat)} - ${saatGoster(saat + 1)}';

/// Haftanin kisa adi. DateTime.weekday 1=Pazartesi oldugu icin 1 cikarilir.
String gunKisaAdi(DateTime d) => _gunler[d.weekday - 1];

/// Saat bilgisini sifirlayip yalnizca bugunun tarihini dondurur.
DateTime bugun() {
  final s = DateTime.now();
  return DateTime(s.year, s.month, s.day);
}
