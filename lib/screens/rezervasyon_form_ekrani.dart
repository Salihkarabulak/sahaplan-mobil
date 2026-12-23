import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/rezervasyon.dart';
import '../models/saha.dart';
import '../utils/tarih.dart';

/// Musteri bilgilerini alip rezervasyon talebi olusturur.
/// Basarili olursa olusan [Rezervasyon] ile geri doner.
class RezervasyonFormEkrani extends StatefulWidget {
  const RezervasyonFormEkrani({
    super.key,
    required this.vt,
    required this.saha,
    required this.tarih,
    required this.saat,
    required this.kullaniciId,
  });

  final Veritabani vt;
  final Saha saha;
  final String tarih; // yyyy-MM-dd
  final int saat;
  final int kullaniciId; // Talebi acan musteri hesabi

  @override
  State<RezervasyonFormEkrani> createState() => _RezervasyonFormEkraniState();
}

class _RezervasyonFormEkraniState extends State<RezervasyonFormEkrani> {
  final _form = GlobalKey<FormState>();
  final _ad = TextEditingController();
  final _telefon = TextEditingController();
  bool _gonderiliyor = false; // Cift tiklamayla iki kayit olusmasin.

  @override
  void dispose() {
    // Controller'lar ekran kapaninca birakilmali.
    _ad.dispose();
    _telefon.dispose();
    super.dispose();
  }

  /// Form gecerliyse talebi kaydeder.
  /// Saat bu arada dolduysa uyari gosterilir ve takvime donulur.
  Future<void> _gonder() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _gonderiliyor = true);
    try {
      final rez = await widget.vt.rezervasyonOlustur(
        sahaId: widget.saha.id!,
        tarih: widget.tarih,
        saat: widget.saat,
        adSoyad: _ad.text,
        telefon: _telefon.text.replaceAll(' ', ''),
        kullaniciId: widget.kullaniciId,
      );
      if (mounted) Navigator.pop(context, rez);
    } on SaatDoluHatasi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rezervasyon Talebi')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Secilen saha ve saat, formun ustunde ozet olarak durur.
            Card(
              child: ListTile(
                leading: const Icon(Icons.event_available),
                title: Text(widget.saha.ad),
                subtitle: Text(
                  '${tarihGoster(widget.tarih, widget.saat)} · ${saatAraligiGoster(widget.saat)}',
                ),
                trailing: Text(
                  '${widget.saha.saatlikUcret.toStringAsFixed(0)} TL',
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ad,
              decoration: const InputDecoration(
                labelText: 'Ad Soyad',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Ad soyad en az 3 karakter olmalı'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _telefon,
              decoration: const InputDecoration(
                labelText: 'Telefon (5xx xxx xx xx)',
                prefixIcon: Icon(Icons.phone_outlined),
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
              validator: (v) =>
                  telefonRegex.hasMatch((v ?? '').replaceAll(' ', ''))
                  ? null
                  : 'Geçerli bir cep telefonu giriniz (Örn: 5321234567)',
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _gonderiliyor ? null : _gonder,
              icon: const Icon(Icons.send),
              label: const Text('Talep Gönder'),
            ),
          ],
        ),
      ),
    );
  }
}
