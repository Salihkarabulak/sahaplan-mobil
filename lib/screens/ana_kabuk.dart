import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/kullanici.dart';
import 'giris_ekrani.dart';
import 'hesap_ekrani.dart';
import 'rezervasyonlarim_ekrani.dart';
import 'saha_listesi_ekrani.dart';
import 'yonetim_ekrani.dart';

/// Uygulamanin alt menusu. Secilen sayfa menunun ustunde kalir.
/// Takvim ve form bu kabugun ustune [Navigator.push] ile acilir.
class AnaKabuk extends StatefulWidget {
  const AnaKabuk({
    super.key,
    required this.vt,
    required this.kullanici,
    required this.onGiris,
    required this.onCikis,
  });

  final Veritabani vt;
  final Kullanici? kullanici;
  final ValueChanged<Kullanici> onGiris;
  final VoidCallback onCikis;

  @override
  State<AnaKabuk> createState() => _AnaKabukState();
}

class _AnaKabukState extends State<AnaKabuk> {
  int _secili = 0;

  /// Girissiz menude hesap yoktur. Giristen sonra menu [Kullanici] sinifindan gelir.
  List<String> get _basliklar =>
      widget.kullanici?.menuBasliklari ?? const ['Sahalar', 'Giriş'];

  @override
  void didUpdateWidget(covariant AnaKabuk oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Giris veya cikis menuyu degistirir; ilk sekmeye donulur.
    if (widget.kullanici?.id != oldWidget.kullanici?.id) {
      _secili = 0;
    }
  }

  /// Menu basligina gore ikon. Basliklar rol menusundeki metinlerle aynidir.
  IconData _ikon(String baslik) => switch (baslik) {
    'Sahalar' => Icons.stadium_outlined,
    'Giriş' => Icons.login,
    'Rezervasyonlarım' => Icons.event_note_outlined,
    'Talepler' => Icons.inbox_outlined,
    'Onaylananlar' => Icons.event_available_outlined,
    'Hesap' => Icons.person_outline,
    _ => Icons.circle_outlined,
  };

  /// Secilen sekmeyi cizer. Sekme degisince sayfa yeniden kurulur, liste tazelenir.
  Widget _sayfa(String baslik) {
    final kullanici = widget.kullanici;
    return switch (baslik) {
      // Yonetici Sahalar'i yonetim listesidir; musteri ve ziyaretci acik listeyi gorur.
      'Sahalar' when kullanici != null && kullanici.yoneticiMi =>
        YonetimSahalariSayfasi(vt: widget.vt),
      'Sahalar' => SahaListesiEkrani(
        vt: widget.vt,
        kullanici: kullanici,
        onGiris: widget.onGiris,
      ),
      'Giriş' => GirisEkrani(vt: widget.vt, onBasari: widget.onGiris),
      'Rezervasyonlarım' => RezervasyonlarimEkrani(
        vt: widget.vt,
        kullaniciId: kullanici!.id!,
      ),
      'Talepler' => TaleplerSayfasi(vt: widget.vt),
      'Onaylananlar' => OnaylananlarSayfasi(vt: widget.vt),
      'Hesap' => HesapEkrani(kullanici: kullanici!, onCikis: widget.onCikis),
      _ => const SizedBox.shrink(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final basliklar = _basliklar;
    final secili = _secili < basliklar.length ? _secili : 0;
    return Scaffold(
      body: _sayfa(basliklar[secili]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: secili,
        onDestinationSelected: (i) => setState(() => _secili = i),
        destinations: [
          for (final baslik in basliklar)
            NavigationDestination(icon: Icon(_ikon(baslik)), label: baslik),
        ],
      ),
    );
  }
}
