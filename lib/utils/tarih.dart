const _gunler = ['Pzt', 'Sal', 'Car', 'Per', 'Cum', 'Cmt', 'Paz'];

String _iki(int n) => n.toString().padLeft(2, '0');

/// Veritabaninda tutulan bicim: 2026-12-21
String tarihAnahtari(DateTime d) => '${d.year}-${_iki(d.month)}-${_iki(d.day)}';

/// Ekranda gosterilen bicim: 21.12.2026
String tarihGoster(String anahtar) {
  final p = anahtar.split('-');
  return '${p[2]}.${p[1]}.${p[0]}';
}

String gunKisaAdi(DateTime d) => _gunler[d.weekday - 1];

DateTime bugun() {
  final s = DateTime.now();
  return DateTime(s.year, s.month, s.day);
}
