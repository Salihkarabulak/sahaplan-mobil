import 'package:material_ui/material_ui.dart';

import '../models/kullanici.dart';

/// Giris yapmis hesabin adini ve rolunu gosterir. Cikis oturumu kapatir.
class HesapEkrani extends StatelessWidget {
  const HesapEkrani({
    super.key,
    required this.kullanici,
    required this.onCikis,
  });

  final Kullanici kullanici;
  final VoidCallback onCikis;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hesap')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_outline),
            title: Text(kullanici.kullaniciAdi),
            subtitle: Text(kullanici.rolAdi),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onCikis, child: const Text('Çıkış')),
        ],
      ),
    );
  }
}
