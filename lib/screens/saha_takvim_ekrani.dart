import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/rezervasyon.dart';
import '../models/saha.dart';
import '../utils/tarih.dart';
import 'rezervasyon_form_ekrani.dart';

/// Secilen sahanin onumuzdeki 7 gunluk musait saatlerini gosterir.
class SahaTakvimEkrani extends StatefulWidget {
  const SahaTakvimEkrani({super.key, required this.vt, required this.saha});

  final Veritabani vt;
  final Saha saha;

  @override
  State<SahaTakvimEkrani> createState() => _SahaTakvimEkraniState();
}

class _SahaTakvimEkraniState extends State<SahaTakvimEkrani> {
  late final _gunler = [
    // Gece yarisindan sonra, dun acilan sahanin kalan saatleri de alinabilsin.
    if (!_gecmisMi(_dun, widget.saha.saatler.last)) _dun,
    for (var i = 0; i < 7; i++) bugun().add(Duration(days: i)),
  ];
  late DateTime _secilenGun = _gunler.first;
  late Future<Set<int>> _dolu;

  @override
  void initState() {
    super.initState();
    _doluSaatleriYukle();
  }

  void _doluSaatleriYukle() {
    _dolu = widget.vt.doluSaatler(widget.saha.id!, tarihAnahtari(_secilenGun));
  }

  static DateTime get _dun => bugun().subtract(const Duration(days: 1));

  static bool _gecmisMi(DateTime gun, int saat) =>
      !baslangicAni(tarihAnahtari(gun), saat).isAfter(DateTime.now());

  Future<void> _rezervasyonYap(int saat) async {
    final rez = await Navigator.push<Rezervasyon>(
      context,
      MaterialPageRoute(
        builder: (_) => RezervasyonFormEkrani(
          vt: widget.vt,
          saha: widget.saha,
          tarih: tarihAnahtari(_secilenGun),
          saat: saat,
        ),
      ),
    );
    if (!mounted) return;
    setState(_doluSaatleriYukle);
    if (rez != null) {
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
          title: const Text('Talebiniz alındı'),
          content: Text(
            'Rezervasyonunuz yönetici onayı bekliyor.\n\n'
            'Takip kodunuz: ${rez.takipKodu}',
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final renk = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.saha.ad)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Gun secimi
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              itemCount: _gunler.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final gun = _gunler[i];
                return ChoiceChip(
                  label: Text('${gunKisaAdi(gun)} ${gun.day}'),
                  selected: gun == _secilenGun,
                  onSelected: (_) => setState(() {
                    _secilenGun = gun;
                    _doluSaatleriYukle();
                  }),
                );
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 16,
              children: [
                _Aciklama(renk: Colors.green, metin: 'Boş'),
                _Aciklama(renk: Colors.red, metin: 'Dolu'),
                _Aciklama(renk: Colors.grey, metin: 'Geçmiş'),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<Set<int>>(
              future: _dolu,
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final dolu = snap.data!;
                return GridView.extent(
                  maxCrossAxisExtent: 120,
                  padding: const EdgeInsets.all(16),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.6,
                  children: [
                    for (final saat in widget.saha.saatler)
                      _SaatKutusu(
                        saat: saat,
                        renk: _gecmisMi(_secilenGun, saat)
                            ? Colors.grey
                            : dolu.contains(saat)
                                ? Colors.red
                                : Colors.green,
                        onTap: _gecmisMi(_secilenGun, saat) || dolu.contains(saat)
                            ? null
                            : () => _rezervasyonYap(saat),
                      ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Saatlik ücret: ${widget.saha.saatlikUcret.toStringAsFixed(0)} TL',
              textAlign: TextAlign.center,
              style: TextStyle(color: renk.primary, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaatKutusu extends StatelessWidget {
  const _SaatKutusu({required this.saat, required this.renk, this.onTap});

  final int saat;
  final MaterialColor renk;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: renk.shade50,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: renk.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                saatGoster(saat),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: renk.shade800,
                ),
              ),
              if (saat >= 24)
                Text(
                  'ertesi gün',
                  style: TextStyle(fontSize: 11, color: renk.shade800),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Aciklama extends StatelessWidget {
  const _Aciklama({required this.renk, required this.metin});

  final MaterialColor renk;
  final String metin;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: renk.shade300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 4),
          Text(metin),
        ],
      );
}
