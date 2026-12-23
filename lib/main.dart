// Uygulamanin giris noktasi.
// Once SQLite surucusu secilir, veritabani acilir, sonra arayuz baslar.

import 'package:material_ui/material_ui.dart';

import 'data/db_fabrika.dart';
import 'data/veritabani.dart';
import 'models/kullanici.dart';
import 'screens/ana_kabuk.dart';

/// Flutter baglantilarini kurar, veritabanini acar ve uygulamayi calistirir.
Future<void> main() async {
  // Veritabani acilmadan once Flutter motorunun hazir olmasi gerekir.
  WidgetsFlutterBinding.ensureInitialized();
  veritabaniSurucusunuAyarla();
  final vt = await Veritabani.ac();
  runApp(SahaPlanUygulamasi(vt: vt));
}

/// Kok widget. Oturum burada tutuldugu icin StatefulWidget'tir.
/// Oturum null ise ziyaretci, dolu ise giris yapmis hesap vardir.
class SahaPlanUygulamasi extends StatefulWidget {
  const SahaPlanUygulamasi({super.key, required this.vt});

  /// Tum ekranlara ayni veritabani nesnesi aktarilir.
  final Veritabani vt;

  @override
  State<SahaPlanUygulamasi> createState() => _SahaPlanUygulamasiState();
}

class _SahaPlanUygulamasiState extends State<SahaPlanUygulamasi> {
  /// Uygulama girissiz baslar. Giris ve cikis bu alani degistirir.
  Kullanici? _kullanici;

  /// Giris veya kayit basarili olunca oturumu acar ve ekrani yeniler.
  void _oturumAc(Kullanici kullanici) {
    setState(() => _kullanici = kullanici);
  }

  /// Cikista oturumu kapatir. Alt menu girissiz hale doner.
  void _oturumKapat() {
    setState(() => _kullanici = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SahaPlan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B8A4C)),
      ),
      home: AnaKabuk(
        vt: widget.vt,
        kullanici: _kullanici,
        onGiris: _oturumAc,
        onCikis: _oturumKapat,
      ),
    );
  }
}
