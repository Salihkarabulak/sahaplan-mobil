import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/kullanici.dart';
import '../models/rezervasyon.dart';
import '../models/saha.dart';
import '../utils/tarih.dart';
import 'giris_ekrani.dart';
import 'rezervasyon_form_ekrani.dart';

/// Secilen sahanin onumuzdeki 7 gunluk musait saatlerini gosterir.
/// Saat kutusu yesil=bos, kirmizi=dolu, gri=gecmis anlamina gelir.
class SahaTakvimEkrani extends StatefulWidget {
  const SahaTakvimEkrani({
    super.key,
    required this.vt,
    required this.saha,
    required this.kullanici,
    required this.onGiris,
  });

  final Veritabani vt;
  final Saha saha;
  final Kullanici? kullanici;
  final ValueChanged<Kullanici> onGiris;

  @override
  State<SahaTakvimEkrani> createState() => _SahaTakvimEkraniState();
}

class _SahaTakvimEkraniState extends State<SahaTakvimEkrani> {
  /// Gosterilecek gunler. Gece kapanan sahada dun de listeye girebilir.
  late final _gunler = [
    // Gece yarisindan sonra, dun acilan sahanin kalan saatleri de alinabilsin.
    if (!_gecmisMi(_dun, widget.saha.saatler.last)) _dun,
    for (var i = 0; i < 7; i++) bugun().add(Duration(days: i)),
  ];
  late DateTime _secilenGun = _gunler.first;
  late Future<Set<int>> _dolu;

  /// Takvim acikken yapilan giris burada tutulur. Ust widget hemen yenilenmeyebilir.
  late Kullanici? _kullanici = widget.kullanici;

  @override
  void initState() {
    super.initState();
    _doluSaatleriYukle(); // Secili gunun dolu saatleri ilk cizimden once istenir.
  }

  @override
  void didUpdateWidget(covariant SahaTakvimEkrani oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Oturum degisirse takvimdeki kullanici da guncellenir.
    if (widget.kullanici != oldWidget.kullanici) {
      _kullanici = widget.kullanici;
    }
  }

  /// Secili gunun dolu saatlerini veritabanindan ister.
  void _doluSaatleriYukle() {
    _dolu = widget.vt.doluSaatler(widget.saha.id!, tarihAnahtari(_secilenGun));
  }

  static DateTime get _dun => bugun().subtract(const Duration(days: 1));

  /// Verilen gun ve saatin baslangici su andan onceyse saat gecmistir.
  static bool _gecmisMi(DateTime gun, int saat) =>
      !baslangicAni(tarihAnahtari(gun), saat).isAfter(DateTime.now());

  /// Bos saate dokununca talep formunu acar.
  /// Giris yoksa once giris istenir; basarili olursa ayni saat formu acilir.
  /// Form basarili donerse talep Rezervasyonlarim'dan izlenir.
  Future<void> _rezervasyonYap(int saat) async {
    var kullanici = _kullanici;
    if (kullanici == null) {
      kullanici = await Navigator.push<Kullanici>(
        context,
        MaterialPageRoute(builder: (_) => GirisEkrani(vt: widget.vt)),
      );
      if (kullanici == null || !mounted) return;
      _kullanici = kullanici;
      widget.onGiris(kullanici);
    }
    // Rezervasyon musteri hesabina baglanir. Yonetici bu formu kullanmaz.
    if (kullanici.yoneticiMi) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rezervasyon için müşteri hesabıyla giriş yapın.'),
        ),
      );
      return;
    }

    final rez = await Navigator.push<Rezervasyon>(
      context,
      MaterialPageRoute(
        builder: (_) => RezervasyonFormEkrani(
          vt: widget.vt,
          saha: widget.saha,
          tarih: tarihAnahtari(_secilenGun),
          saat: saat,
          kullaniciId: kullanici!.id!,
        ),
      ),
    );
    if (!mounted) return;
    // Form iptal edilse bile saat dolmus olabilir; takvim yenilenir.
    setState(_doluSaatleriYukle);
    if (rez != null) {
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
          title: const Text('Talebiniz alındı'),
          content: const Text(
            'Talebiniz alındı, Rezervasyonlarım’dan takip edebilirsiniz.',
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
          // Yatay gun secimi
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
                        // Once gecmis, sonra dolu, aksi halde bos.
                        renk: _gecmisMi(_secilenGun, saat)
                            ? Colors.grey
                            : dolu.contains(saat)
                            ? Colors.red
                            : Colors.green,
                        // Gecmis veya dolu saate basilamaz.
                        onTap:
                            _gecmisMi(_secilenGun, saat) || dolu.contains(saat)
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
              style: TextStyle(
                color: renk.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Takvimdeki tek saat kutusu. [onTap] null ise kutu tiklanamaz.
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
              // 24 ve uzeri saatler ertesi gunun sabahidir.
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

/// Takvim ustundeki renk aciklamasi: renk kutusu ve kisa metin.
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
