const _gunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

String _iki(int n) => n.toString().padLeft(2, '0');

/// Veritabaninda tutulan bicim: 2026-12-21
String tarihAnahtari(DateTime d) => '${d.year}-${_iki(d.month)}-${_iki(d.day)}';

/// Rezervasyonun gercek baslangic ani. [saat] 24 ve uzeriyse ertesi gune gecer.
DateTime baslangicAni(String anahtar, int saat) {
  final [yil, ay, gun] = anahtar.split('-').map(int.parse).toList();
  return DateTime(yil, ay, gun, saat);
}

/// Ekranda gosterilen gercek takvim gunu: 21.12.2026
String tarihGoster(String anahtar, int saat) {
  final d = baslangicAni(anahtar, saat);
  return '${_iki(d.day)}.${_iki(d.month)}.${d.year}';
}

/// 9 -> 09:00, 25 -> 01:00
String saatGoster(int saat) => '${_iki(saat % 24)}:00';

/// 25 -> 01:00 - 02:00
String saatAraligiGoster(int saat) =>
    '${saatGoster(saat)} - ${saatGoster(saat + 1)}';

String gunKisaAdi(DateTime d) => _gunler[d.weekday - 1];

DateTime bugun() {
  final s = DateTime.now();
  return DateTime(s.year, s.month, s.day);
}
