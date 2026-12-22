import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../data/veritabani.dart';
import '../models/saha.dart';
import '../utils/tarih.dart';

/// Yonetici icin yeni saha ekleme formu. Eklenirse `true` ile geri doner.
class SahaEkleEkrani extends StatefulWidget {
  const SahaEkleEkrani({super.key, required this.vt});

  final Veritabani vt;

  @override
  State<SahaEkleEkrani> createState() => _SahaEkleEkraniState();
}

class _SahaEkleEkraniState extends State<SahaEkleEkrani> {
  final _form = GlobalKey<FormState>();
  final _ad = TextEditingController();
  final _zemin = TextEditingController(text: 'Suni Çim');
  final _ucret = TextEditingController();
  bool _kapaliMi = true;
  int _acilis = 9;
  int _kapanis = 23;

  @override
  void dispose() {
    _ad.dispose();
    _zemin.dispose();
    _ucret.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    if (!_form.currentState!.validate()) return;
    try {
      await widget.vt.sahaEkle(Saha(
        ad: _ad.text.trim(),
        kapaliMi: _kapaliMi,
        zemin: _zemin.text.trim(),
        saatlikUcret: double.parse(_ucret.text.replaceAll(',', '.')),
        acilisSaati: _acilis,
        kapanisSaati: _kapanis,
      ));
      if (mounted) Navigator.pop(context, true);
    } on DatabaseException catch (e) {
      if (!mounted || !e.isUniqueConstraintError()) rethrow;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bu isimde bir saha zaten var.')),
      );
    }
  }

  DropdownButtonFormField<int> _saatSecici({
    required String etiket,
    required int deger,
    required Iterable<int> secenekler,
    required ValueChanged<int> degisti,
  }) =>
      DropdownButtonFormField<int>(
        initialValue: deger,
        decoration: InputDecoration(labelText: etiket, border: const OutlineInputBorder()),
        items: [
          for (final s in secenekler)
            DropdownMenuItem(value: s, child: Text('${s.toString().padLeft(2, '0')}:00')),
        ],
        onChanged: (v) => setState(() => degisti(v!)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saha Ekle')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _ad,
              decoration: const InputDecoration(labelText: 'Saha Adı', border: OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Saha adı gerekli' : null,
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Kapalı'), icon: Icon(Icons.home_work_outlined)),
                ButtonSegment(value: false, label: Text('Açık'), icon: Icon(Icons.wb_sunny_outlined)),
              ],
              selected: {_kapaliMi},
              onSelectionChanged: (s) => setState(() => _kapaliMi = s.first),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _zemin,
              decoration: const InputDecoration(labelText: 'Zemin Türü', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ucret,
              decoration: const InputDecoration(
                labelText: 'Saatlik Ücret',
                suffixText: 'TL',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final u = double.tryParse((v ?? '').replaceAll(',', '.'));
                return (u == null || u <= 0) ? "Saatlik ücret 0'dan büyük olmalıdır" : null;
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _saatSecici(
                    etiket: 'Açılış',
                    deger: _acilis,
                    secenekler: [for (var i = 0; i <= 23; i++) i],
                    degisti: (v) => _acilis = v,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _saatSecici(
                    etiket: 'Kapanış',
                    deger: _kapanis,
                    secenekler: [for (var i = 1; i <= 24; i++) i],
                    degisti: (v) => _kapanis = v,
                  ),
                ),
              ],
            ),
            if (_kapanis == _acilis)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Açılış ve kapanış saati aynı olamaz.',
                    style: TextStyle(color: Colors.red)),
              )
            else if (_kapanis < _acilis)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Kapanış: ertesi gün ${saatGoster(_kapanis)}'),
              ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _kapanis != _acilis ? _kaydet : null,
              icon: const Icon(Icons.save),
              label: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}
