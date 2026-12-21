import 'package:material_ui/material_ui.dart';

import 'data/db_fabrika.dart';
import 'data/veritabani.dart';
import 'screens/saha_listesi_ekrani.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  veritabaniSurucusunuAyarla();
  final vt = await Veritabani.ac();
  runApp(SahaPlanUygulamasi(vt: vt));
}

class SahaPlanUygulamasi extends StatelessWidget {
  const SahaPlanUygulamasi({super.key, required this.vt});

  final Veritabani vt;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SahaPlan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B8A4C)),
      ),
      home: SahaListesiEkrani(vt: vt),
    );
  }
}
