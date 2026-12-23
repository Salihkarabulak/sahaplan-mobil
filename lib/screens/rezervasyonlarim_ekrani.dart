import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/rezervasyon.dart';

/// Giris yapan musterinin kendi rezervasyonlarini listeler.
/// Bekleyen veya onayli ve henuz bitmemis kayit iptal edilebilir.
class RezervasyonlarimEkrani extends StatefulWidget {
  const RezervasyonlarimEkrani({
    super.key,
    required this.vt,
    required this.kullaniciId,
  });

  final Veritabani vt;
  final int kullaniciId;

  @override
  State<RezervasyonlarimEkrani> createState() => _RezervasyonlarimEkraniState();
}

class _RezervasyonlarimEkraniState extends State<RezervasyonlarimEkrani> {
  late Future<List<Rezervasyon>> _liste;

  @override
  void initState() {
    super.initState();
    _yukle(); // Ilk acilista musterinin kayitlari istenir.
  }

  /// Yalnizca bu musterinin kayitlarini ister.
  void _yukle() {
    _liste = widget.vt.kullaniciRezervasyonlari(widget.kullaniciId);
  }

  /// Iptal onayi alir. Kabul edilirse saat yeniden bosalir ve liste yenilenir.
  Future<void> _iptalEt(Rezervasyon r) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rezervasyon iptal edilsin mi?'),
        content: Text(
          '${r.sahaAdi}\n${r.zamanMetni}\n\n'
          'Bu saat yeniden rezervasyona açılacak.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('İptal Et'),
          ),
        ],
      ),
    );
    if (onay != true) return;
    await widget.vt.musteriIptal(r.id!, widget.kullaniciId);
    if (!mounted) return;
    setState(_yukle);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Rezervasyon iptal edildi.')));
  }

  /// Duruma gore etiket rengi. Ayri sinif yerine enum uzerinden secilir.
  MaterialColor _etiketRengi(RezervasyonDurumu durum) => switch (durum) {
    RezervasyonDurumu.beklemede => Colors.orange,
    RezervasyonDurumu.onaylandi => Colors.green,
    RezervasyonDurumu.reddedildi => Colors.red,
    RezervasyonDurumu.iptal => Colors.grey,
  };

  /// Bekleyen veya onayli ve saati bitmemis kayit iptal edilebilir.
  bool _iptalEdilebilir(Rezervasyon r) =>
      !r.bittiMi &&
      (r.durum == RezervasyonDurumu.beklemede ||
          r.durum == RezervasyonDurumu.onaylandi);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rezervasyonlarım')),
      body: FutureBuilder<List<Rezervasyon>>(
        future: _liste,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final liste = snap.data!;
          if (liste.isEmpty) {
            return const Center(child: Text('Henüz rezervasyonunuz yok.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: liste.length,
            itemBuilder: (context, i) {
              final r = liste[i];
              final renk = _etiketRengi(r.durum);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r.sahaAdi ?? '',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Chip(
                            label: Text(r.durum.etiket),
                            labelStyle: TextStyle(
                              color: renk.shade800,
                              fontSize: 12,
                            ),
                            backgroundColor: renk.shade50,
                            side: BorderSide(color: renk.shade200),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      Text(r.zamanMetni),
                      Text('${r.adSoyad} · ${r.telefon}'),
                      if (_iptalEdilebilir(r))
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => _iptalEt(r),
                            child: const Text('İptal'),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
