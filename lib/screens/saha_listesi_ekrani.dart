import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/kullanici.dart';
import '../models/saha.dart';
import 'saha_takvim_ekrani.dart';

/// Aktif hali sahalari listeler. Alt menudeki Sahalar sekmesidir.
/// Girissiz de gezilebilir. Rezervasyon icin giris gerekir.
class SahaListesiEkrani extends StatefulWidget {
  const SahaListesiEkrani({
    super.key,
    required this.vt,
    required this.kullanici,
    required this.onGiris,
  });

  final Veritabani vt;
  final Kullanici? kullanici;
  final ValueChanged<Kullanici> onGiris;

  @override
  State<SahaListesiEkrani> createState() => _SahaListesiEkraniState();
}

class _SahaListesiEkraniState extends State<SahaListesiEkrani> {
  /// Ekran ilk acildiginda baslayan saha sorgusu. FutureBuilder bunu bekler.
  late Future<List<Saha>> _sahalar;

  @override
  void initState() {
    super.initState();
    _sahalar = widget.vt.sahalar(); // Aktif sahalar ilk cizimden once istenir.
  }

  /// Listeyi yeniden yukler. Asagi cekilince cagrilir.
  Future<void> _yenile() async {
    // Suslu parantez sart: `=>` Future dondurur ve setState hata verir.
    setState(() {
      _sahalar = widget.vt.sahalar();
    });
    await _sahalar;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SahaPlan')),
      body: FutureBuilder<List<Saha>>(
        future: _sahalar,
        builder: (context, snap) {
          // Sorgu bitmeden yukleniyor gostergesi cizilir.
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final sahalar = snap.data!;
          if (sahalar.isEmpty) {
            return const Center(
              child: Text('Şu anda aktif halı saha bulunmamaktadır.'),
            );
          }
          return RefreshIndicator(
            onRefresh: _yenile,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: sahalar.length,
              itemBuilder: (context, i) => _SahaKarti(
                saha: sahalar[i],
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SahaTakvimEkrani(
                      vt: widget.vt,
                      saha: sahalar[i],
                      kullanici: widget.kullanici,
                      onGiris: widget.onGiris,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Listedeki tek bir saha karti. Dokunulunca [onTap] calisir.
class _SahaKarti extends StatelessWidget {
  const _SahaKarti({required this.saha, required this.onTap});

  final Saha saha;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final renk = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: renk.primaryContainer,
          child: Icon(
            saha.kapaliMi ? Icons.home_work_outlined : Icons.wb_sunny_outlined,
          ),
        ),
        title: Text(
          saha.ad,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${saha.turAdi} · ${saha.zemin}\n'
          '${saha.acilisSaati}:00 - ${saha.kapanisSaati}:00',
        ),
        isThreeLine: true,
        trailing: Text(
          '${saha.saatlikUcret.toStringAsFixed(0)} TL\n/saat',
          textAlign: TextAlign.end,
          style: TextStyle(
            color: renk.primary,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
