import 'package:material_ui/material_ui.dart';

import '../data/veritabani.dart';
import '../models/kullanici.dart';

/// Kullanici adi ve sifre ile giris veya musteri kaydi yapar.
/// Takvimden acilirsa [Kullanici] ile geri doner.
/// Alt menudeki Giris sekmesinde [onBasari] cagrilir, ekran kapanmaz.
class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key, required this.vt, this.onBasari});

  final Veritabani vt;
  final ValueChanged<Kullanici>? onBasari;

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _form = GlobalKey<FormState>();
  final _kullaniciAdi = TextEditingController();
  final _sifre = TextEditingController();
  bool _kayitModu = false; // false: giris, true: yeni musteri kaydi
  bool _gonderiliyor = false;
  String? _hata;

  @override
  void dispose() {
    // Controller'lar ekran kapaninca birakilmali.
    _kullaniciAdi.dispose();
    _sifre.dispose();
    super.dispose();
  }

  /// Giris ve kayit arasinda gecer. Onceki hata temizlenir.
  void _moduDegistir() {
    setState(() {
      _kayitModu = !_kayitModu;
      _hata = null;
    });
  }

  /// Formu dogrular. Giriste hesabi bulur, kayitta yeni musteri olusturur.
  Future<void> _gonder() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _gonderiliyor = true;
      _hata = null;
    });

    try {
      final Kullanici? kullanici;
      if (_kayitModu) {
        kullanici = await widget.vt.musteriKaydet(
          kullaniciAdi: _kullaniciAdi.text,
          sifre: _sifre.text,
        );
      } else {
        kullanici = await widget.vt.girisYap(_kullaniciAdi.text, _sifre.text);
        if (kullanici == null) {
          if (!mounted) return;
          setState(() {
            _gonderiliyor = false;
            _hata = 'Kullanıcı adı veya şifre hatalı';
          });
          return;
        }
      }
      if (!mounted) return;
      // Sekmede oturum kabuga yazilir. Takvim girisinde onceki ekrana donulur.
      if (widget.onBasari != null) {
        widget.onBasari!(kullanici);
      } else {
        Navigator.pop(context, kullanici);
      }
    } on KullaniciAdiAlinmisHatasi catch (e) {
      if (!mounted) return;
      setState(() {
        _gonderiliyor = false;
        _hata = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_kayitModu ? 'Kayıt Ol' : 'Giriş')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              _kayitModu
                  ? 'Rezervasyon için müşteri hesabı oluşturun.'
                  : 'Müşteri veya yönetici hesabınızla giriş yapın.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _kullaniciAdi,
              decoration: const InputDecoration(
                labelText: 'Kullanıcı Adı',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Kullanıcı adı en az 3 karakter olmalı'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _sifre,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Şifre',
                prefixIcon: Icon(Icons.lock_outline),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.length < 4)
                  ? 'Şifre en az 4 karakter olmalı'
                  : null,
            ),
            if (_hata != null) ...[
              const SizedBox(height: 12),
              Text(
                _hata!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _gonderiliyor ? null : _gonder,
              child: Text(_kayitModu ? 'Kayıt Ol ve Giriş' : 'Giriş'),
            ),
            TextButton(
              onPressed: _gonderiliyor ? null : _moduDegistir,
              child: Text(_kayitModu ? 'Zaten hesabım var' : 'Kayıt Ol'),
            ),
          ],
        ),
      ),
    );
  }
}
