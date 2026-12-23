// OOP modellerinin testleri: kalitim, override ve fabrikadan dogru alt sinif.

import 'package:flutter_test/flutter_test.dart';
import 'package:sahaplan_mobil/models/kullanici.dart';
import 'package:sahaplan_mobil/models/rezervasyon.dart';
import 'package:sahaplan_mobil/models/saha.dart';
import 'package:sahaplan_mobil/models/veritabani_kaydi.dart';

void main() {
  test('saha ve rezervasyon ortak kayit tipiyle toMap uretir', () {
    const kayitlar = <VeritabaniKaydi>[
      Saha(id: 1, ad: 'Yıldız Halı Saha', saatlikUcret: 1200),
      Rezervasyon(
        id: 2,
        sahaId: 1,
        tarih: '2026-12-25',
        saat: 20,
        adSoyad: 'Ali Veli',
        telefon: '5321234567',
      ),
    ];

    // Cagiran taraf alt sinifi bilmeden toMap cagirabilir.
    expect(kayitlar[0].toMap()['ad'], 'Yıldız Halı Saha');
    expect(kayitlar[1].toMap()['saat'], 20);
  });

  test('fromMap role gore musteri veya yonetici uretir', () {
    final musteri = Kullanici.fromMap({
      'id': 1,
      'kullanici_adi': 'ali',
      'sifre': '1234',
      'rol': 'MUSTERI',
    });
    final yonetici = Kullanici.fromMap({
      'id': 2,
      'kullanici_adi': 'admin',
      'sifre': '1234',
      'rol': 'YONETICI',
    });

    expect(musteri, isA<Musteri>());
    expect(yonetici, isA<Yonetici>());
    expect(musteri.rolAdi, 'Müşteri');
    expect(yonetici.rolAdi, 'Yönetici');
    expect(musteri.yoneticiMi, isFalse);
    expect(yonetici.yoneticiMi, isTrue);
  });

  test('ayni Kullanici tipi role gore farkli menu dondurur', () {
    const Kullanici musteri = Musteri(kullaniciAdi: 'ali', sifre: '1234');
    const Kullanici yonetici = Yonetici(kullaniciAdi: 'admin', sifre: '1234');

    expect(musteri.menuBasliklari, ['Sahalar', 'Rezervasyonlarım', 'Hesap']);
    expect(yonetici.menuBasliklari, [
      'Talepler',
      'Onaylananlar',
      'Sahalar',
      'Hesap',
    ]);
    expect(musteri.toMap()['rol'], 'MUSTERI');
    expect(yonetici.toMap()['rol'], 'YONETICI');
  });
}
