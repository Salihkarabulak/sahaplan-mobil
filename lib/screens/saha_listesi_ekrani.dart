import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/saha.dart';
import 'saha_takvim_ekrani.dart';
import 'yonetim_ekrani.dart';

/// Ana ekran: aktif hali sahalari listeler.
class SahaListesiEkrani extends StatefulWidget {
  const SahaListesiEkrani({super.key, required this.vt});

  final Veritabani vt;

  @override
  State<SahaListesiEkrani> createState() => _SahaListesiEkraniState();
}

class _SahaListesiEkraniState extends State<SahaListesiEkrani> {
  late Future<List<Saha>> _sahalar;

  @override
  void initState() {
    super.initState();
    _sahalar = widget.vt.sahalar();
  }

  Future<void> _yenile() async {
    // Suslu parantez sart: `=>` Future dondurur ve setState hata verir.
    setState(() {
      _sahalar = widget.vt.sahalar();
    });
    await _sahalar;
  }

  Future<void> _yoneticiGirisi() async {
    final girdi = await showDialog<bool>(
      context: context,
      builder: (_) => const YoneticiPinDialog(),
    );
    if (girdi != true || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => YonetimEkrani(vt: widget.vt)),
    );
    _yenile(); // yonetici saha eklemis veya kapatmis olabilir
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SahaPlan'),
        actions: [
          IconButton(
            tooltip: 'Yönetici Girişi',
            icon: const Icon(Icons.admin_panel_settings_outlined),
            onPressed: _yoneticiGirisi,
          ),
        ],
      ),
      body: FutureBuilder<List<Saha>>(
        future: _sahalar,
        builder: (context, snap) {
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
                    builder: (_) =>
                        SahaTakvimEkrani(vt: widget.vt, saha: sahalar[i]),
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
          child: Icon(saha.kapaliMi ? Icons.home_work_outlined : Icons.wb_sunny_outlined),
        ),
        title: Text(saha.ad, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${saha.turAdi} · ${saha.zemin}\n'
          '${saha.acilisSaati}:00 - ${saha.kapanisSaati}:00',
        ),
        isThreeLine: true,
        trailing: Text(
          '${saha.saatlikUcret.toStringAsFixed(0)} TL\n/saat',
          textAlign: TextAlign.end,
          style: TextStyle(color: renk.primary, fontWeight: FontWeight.bold),
        ),
        onTap: onTap,
      ),
    );
  }
}
