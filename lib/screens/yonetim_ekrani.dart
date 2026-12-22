import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/rezervasyon.dart';
import '../models/saha.dart';
import 'saha_ekle_ekrani.dart';

/// Demo amacli sabit yonetici PIN'i. Gercek uygulamada sunucuda dogrulanmali.
const yoneticiPin = '1234';

class YoneticiPinDialog extends StatefulWidget {
  const YoneticiPinDialog({super.key});

  @override
  State<YoneticiPinDialog> createState() => _YoneticiPinDialogState();
}

class _YoneticiPinDialogState extends State<YoneticiPinDialog> {
  final _pin = TextEditingController();
  String? _hata;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _kontrolEt() {
    if (_pin.text == yoneticiPin) {
      Navigator.pop(context, true);
    } else {
      setState(() => _hata = 'PIN hatalı');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yönetici Girişi'),
      content: TextField(
        controller: _pin,
        autofocus: true,
        obscureText: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: 'PIN', errorText: _hata),
        onSubmitted: (_) => _kontrolEt(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(onPressed: _kontrolEt, child: const Text('Giriş')),
      ],
    );
  }
}

/// Yonetici paneli: bekleyen talepler, onaylananlar ve saha yonetimi.
class YonetimEkrani extends StatelessWidget {
  const YonetimEkrani({super.key, required this.vt});

  final Veritabani vt;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Yönetim'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.inbox_outlined), text: 'Talepler'),
              Tab(icon: Icon(Icons.event_available_outlined), text: 'Onaylananlar'),
              Tab(icon: Icon(Icons.stadium_outlined), text: 'Sahalar'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _TaleplerSekmesi(vt: vt),
            _OnaylananlarSekmesi(vt: vt),
            _SahalarSekmesi(vt: vt),
          ],
        ),
      ),
    );
  }
}

// ---------------- Talepler ----------------

class _TaleplerSekmesi extends StatefulWidget {
  const _TaleplerSekmesi({required this.vt});

  final Veritabani vt;

  @override
  State<_TaleplerSekmesi> createState() => _TaleplerSekmesiState();
}

class _TaleplerSekmesiState extends State<_TaleplerSekmesi> {
  late Future<List<Rezervasyon>> _talepler;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  void _yukle() {
    _talepler = widget.vt.rezervasyonlar(durum: RezervasyonDurumu.beklemede);
  }

  Future<void> _karar(Rezervasyon r, RezervasyonDurumu yeni) async {
    await widget.vt.durumGuncelle(r.id!, yeni);
    if (!mounted) return;
    setState(_yukle);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${r.takipKodu}: ${yeni.etiket}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Rezervasyon>>(
      future: _talepler,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final talepler = snap.data!;
        if (talepler.isEmpty) {
          return const Center(child: Text('Bekleyen talep yok.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: talepler.length,
          itemBuilder: (context, i) {
            final r = talepler[i];
            return Card(
              child: ListTile(
                title: Text(r.sahaAdi ?? ''),
                subtitle: Text(
                  '${r.zamanMetni}\n'
                  '${r.adSoyad} · ${r.telefon}\n${r.takipKodu}',
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Onayla',
                      icon: const Icon(Icons.check_circle, color: Colors.green),
                      onPressed: () => _karar(r, RezervasyonDurumu.onaylandi),
                    ),
                    IconButton(
                      tooltip: 'Reddet',
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      onPressed: () => _karar(r, RezervasyonDurumu.reddedildi),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ---------------- Onaylananlar ----------------

class _OnaylananlarSekmesi extends StatefulWidget {
  const _OnaylananlarSekmesi({required this.vt});

  final Veritabani vt;

  @override
  State<_OnaylananlarSekmesi> createState() => _OnaylananlarSekmesiState();
}

class _OnaylananlarSekmesiState extends State<_OnaylananlarSekmesi> {
  late Future<List<Rezervasyon>> _onaylananlar;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  void _yukle() {
    _onaylananlar = widget.vt.rezervasyonlar(durum: RezervasyonDurumu.onaylandi);
  }

  Future<void> _iptalEt(Rezervasyon r) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rezervasyon iptal edilsin mi?'),
        content: Text(
          '${r.sahaAdi}\n${r.zamanMetni}\n${r.adSoyad} · ${r.telefon}\n\n'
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
    await widget.vt.durumGuncelle(r.id!, RezervasyonDurumu.iptal);
    if (!mounted) return;
    setState(_yukle);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${r.takipKodu}: ${RezervasyonDurumu.iptal.etiket}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Rezervasyon>>(
      future: _onaylananlar,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        // Once yaklasanlar (en yakin ustte), sonra bitenler (en yeni ustte).
        final liste = [
          ...snap.data!.where((r) => !r.bittiMi),
          ...snap.data!.reversed.where((r) => r.bittiMi),
        ];
        if (liste.isEmpty) {
          return const Center(child: Text('Onaylanmış rezervasyon yok.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: liste.length,
          itemBuilder: (context, i) {
            final r = liste[i];
            return Card(
              child: ListTile(
                enabled: !r.bittiMi,
                title: Text(r.sahaAdi ?? ''),
                subtitle: Text(
                  '${r.zamanMetni}\n'
                  '${r.adSoyad} · ${r.telefon}\n${r.takipKodu}',
                ),
                isThreeLine: true,
                trailing: r.bittiMi
                    ? const Text('Geçmiş')
                    : IconButton(
                        tooltip: 'Rezervasyonu İptal Et',
                        icon: const Icon(Icons.event_busy, color: Colors.red),
                        onPressed: () => _iptalEt(r),
                      ),
              ),
            );
          },
        );
      },
    );
  }
}

// ---------------- Sahalar ----------------

class _SahalarSekmesi extends StatefulWidget {
  const _SahalarSekmesi({required this.vt});

  final Veritabani vt;

  @override
  State<_SahalarSekmesi> createState() => _SahalarSekmesiState();
}

class _SahalarSekmesiState extends State<_SahalarSekmesi> {
  late Future<List<Saha>> _sahalar;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  void _yukle() {
    _sahalar = widget.vt.sahalar(sadeceAktif: false);
  }

  /// [saha] verilmezse yeni saha ekler, verilirse onu duzenler.
  Future<void> _sahaFormu([Saha? saha]) async {
    final kaydedildi = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => SahaEkleEkrani(vt: widget.vt, saha: saha)),
    );
    if (kaydedildi == true && mounted) setState(_yukle);
  }

  Future<void> _sahaSil(Saha saha) async {
    final adet = await widget.vt.rezervasyonSayisi(saha.id!);
    if (!mounted) return;
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Saha silinsin mi?'),
        content: Text(
          '"${saha.ad}" kalıcı olarak silinecek.'
          '${adet > 0 ? ' Bu sahaya ait $adet rezervasyon kaydı da silinecek.' : ''}'
          '\n\nBu işlem geri alınamaz.',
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
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (onay != true) return;
    await widget.vt.sahaSil(saha.id!);
    if (!mounted) return;
    setState(_yukle);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${saha.ad} silindi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _sahaFormu,
        icon: const Icon(Icons.add),
        label: const Text('Saha Ekle'),
      ),
      body: FutureBuilder<List<Saha>>(
        future: _sahalar,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final sahalar = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            children: [
              for (final s in sahalar)
                Card(
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.only(left: 4, right: 12),
                    horizontalTitleGap: 4,
                    secondary: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Sahayı Sil',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_outline),
                          color: Theme.of(context).colorScheme.error,
                          onPressed: () => _sahaSil(s),
                        ),
                        IconButton(
                          tooltip: 'Sahayı Düzenle',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _sahaFormu(s),
                        ),
                      ],
                    ),
                    title: Text(s.ad),
                    subtitle: Text(
                      '${s.turAdi} · ${s.saatlikUcret.toStringAsFixed(0)} TL · '
                      '${s.acilisSaati}:00-${s.kapanisSaati}:00',
                    ),
                    value: s.aktifMi,
                    onChanged: (aktif) async {
                      await widget.vt.sahaAktiflikDegistir(s.id!, aktif);
                      if (mounted) setState(_yukle);
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
