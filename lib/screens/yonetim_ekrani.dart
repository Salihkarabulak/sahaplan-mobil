import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/rezervasyon.dart';
import '../models/saha.dart';
import 'saha_ekle_ekrani.dart';

// Alt menudeki yonetici sayfalari. Her biri kendi basligini cizer.

/// Bekleyen rezervasyonlari listeler; yonetici onaylar veya reddeder.
class TaleplerSayfasi extends StatefulWidget {
  const TaleplerSayfasi({super.key, required this.vt});

  final Veritabani vt;

  @override
  State<TaleplerSayfasi> createState() => _TaleplerSayfasiState();
}

class _TaleplerSayfasiState extends State<TaleplerSayfasi> {
  late Future<List<Rezervasyon>> _talepler;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  /// Yalnizca BEKLEMEDE durumundaki kayitlari ister.
  void _yukle() {
    _talepler = widget.vt.rezervasyonlar(durum: RezervasyonDurumu.beklemede);
  }

  /// Talebi onaylar veya reddeder, sonra listeyi yeniler.
  /// Reddedilen saatin takvimde yeniden bos gorunmesi veritabani kuralidir.
  Future<void> _karar(Rezervasyon r, RezervasyonDurumu yeni) async {
    await widget.vt.durumGuncelle(r.id!, yeni);
    if (!mounted) return;
    setState(_yukle);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(
      SnackBar(content: Text('${r.sahaAdi}: ${yeni.etiket}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Talepler')),
      body: FutureBuilder<List<Rezervasyon>>(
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
                    '${r.adSoyad} · ${r.telefon}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Onayla',
                        icon: const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                        ),
                        onPressed: () => _karar(r, RezervasyonDurumu.onaylandi),
                      ),
                      IconButton(
                        tooltip: 'Reddet',
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        onPressed: () =>
                            _karar(r, RezervasyonDurumu.reddedildi),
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

// ---------------- Onaylananlar ----------------

/// Onaylanmis rezervasyonlari listeler. Bitmemis olanlar iptal edilebilir.
class OnaylananlarSayfasi extends StatefulWidget {
  const OnaylananlarSayfasi({super.key, required this.vt});

  final Veritabani vt;

  @override
  State<OnaylananlarSayfasi> createState() => _OnaylananlarSayfasiState();
}

class _OnaylananlarSayfasiState extends State<OnaylananlarSayfasi> {
  late Future<List<Rezervasyon>> _onaylananlar;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  /// Yalnizca ONAYLANDI durumundaki kayitlari ister.
  void _yukle() {
    _onaylananlar = widget.vt.rezervasyonlar(
      durum: RezervasyonDurumu.onaylandi,
    );
  }

  /// Onay ister; kabul edilirse durumu IPTAL yapar ve saati yeniden acar.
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
      SnackBar(
        content: Text('${r.sahaAdi}: ${RezervasyonDurumu.iptal.etiket}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Onaylananlar')),
      body: FutureBuilder<List<Rezervasyon>>(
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
                    '${r.adSoyad} · ${r.telefon}',
                  ),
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
      ),
    );
  }
}

// ---------------- Sahalar ----------------

/// Tum sahalari listeler: ekleme, duzenleme, silme ve aktif/pasif.
/// Yonetici menusundeki Sahalar bu sayfadir; herkese acik liste degildir.
class YonetimSahalariSayfasi extends StatefulWidget {
  const YonetimSahalariSayfasi({super.key, required this.vt});

  final Veritabani vt;

  @override
  State<YonetimSahalariSayfasi> createState() => _YonetimSahalariSayfasiState();
}

class _YonetimSahalariSayfasiState extends State<YonetimSahalariSayfasi> {
  late Future<List<Saha>> _sahalar;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  /// Pasif sahalar da gelsin diye [sadeceAktif] false verilir.
  void _yukle() {
    _sahalar = widget.vt.sahalar(sadeceAktif: false);
  }

  /// [saha] verilmezse yeni saha ekler, verilirse onu duzenler.
  Future<void> _sahaFormu([Saha? saha]) async {
    final kaydedildi = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SahaEkleEkrani(vt: widget.vt, saha: saha),
      ),
    );
    if (kaydedildi == true && mounted) setState(_yukle);
  }

  /// Silmeden once kac rezervasyonun gidecegini gosterir ve onay ister.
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
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${saha.ad} silindi.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sahalar')),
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
            // Alttaki bosluk, ekle dugmesinin son karti kapatmamasi icindir.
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
                      // Anahtar degisince saha hemen aktif veya pasif olur.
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
