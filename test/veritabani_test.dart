import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sahaplan_mobil/data/veritabani.dart';
import 'package:sahaplan_mobil/models/rezervasyon.dart';
import 'package:sahaplan_mobil/models/saha.dart';
import 'package:sahaplan_mobil/utils/tarih.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Veritabani vt;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    vt = await Veritabani.ac(yol: inMemoryDatabasePath);
  });

  tearDown(() => vt.kapat());

  test('ilk acilista 3 ornek saha gelir', () async {
    expect((await vt.sahalar()).length, 3);
  });

  test('pasif saha listede gorunmez, yonetici listesinde gorunur', () async {
    final saha = (await vt.sahalar()).first;
    await vt.sahaAktiflikDegistir(saha.id!, false);
    expect((await vt.sahalar()).length, 2);
    expect((await vt.sahalar(sadeceAktif: false)).length, 3);
  });

  test('saha eklenir, ayni isim ikinci kez eklenemez', () async {
    await vt.sahaEkle(const Saha(ad: 'Yeni Saha', saatlikUcret: 1000));
    expect((await vt.sahalar()).any((s) => s.ad == 'Yeni Saha'), isTrue);
    expect(
      () => vt.sahaEkle(const Saha(ad: 'Yeni Saha', saatlikUcret: 1000)),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('rezervasyon olusur, takip kodu TKP-XXXXXX bicimindedir', () async {
    final saha = (await vt.sahalar()).first;
    final rez = await vt.rezervasyonOlustur(
      sahaId: saha.id!, tarih: '2026-12-25', saat: 20,
      adSoyad: 'Ali Veli', telefon: '5321234567',
    );
    expect(rez.takipKodu, matches(RegExp(r'^TKP-[0-9A-F]{6}$')));
    expect(rez.durum, RezervasyonDurumu.beklemede);
    expect(await vt.doluSaatler(saha.id!, '2026-12-25'), {20});
  });

  test('ayni saate ikinci aktif rezervasyon yapilamaz', () async {
    final saha = (await vt.sahalar()).first;
    Future<Rezervasyon> yap() => vt.rezervasyonOlustur(
          sahaId: saha.id!, tarih: '2026-12-25', saat: 20,
          adSoyad: 'Ali Veli', telefon: '5321234567',
        );
    await yap();
    expect(yap, throwsA(isA<SaatDoluHatasi>()));
  });

  test('reddedilen rezervasyonun saati tekrar alinabilir', () async {
    final saha = (await vt.sahalar()).first;
    final ilk = await vt.rezervasyonOlustur(
      sahaId: saha.id!, tarih: '2026-12-25', saat: 20,
      adSoyad: 'Ali Veli', telefon: '5321234567',
    );
    await vt.durumGuncelle(ilk.id!, RezervasyonDurumu.reddedildi);
    expect(await vt.doluSaatler(saha.id!, '2026-12-25'), isEmpty);

    await vt.rezervasyonOlustur(
      sahaId: saha.id!, tarih: '2026-12-25', saat: 20,
      adSoyad: 'Ayse Kaya', telefon: '05551234567',
    );
    expect(await vt.doluSaatler(saha.id!, '2026-12-25'), {20});
  });

  test('bekleyen talepler saha adiyla gelir, onaylaninca listeden cikar', () async {
    final saha = (await vt.sahalar()).first;
    final rez = await vt.rezervasyonOlustur(
      sahaId: saha.id!, tarih: '2026-12-25', saat: 18,
      adSoyad: 'Ali Veli', telefon: '5321234567',
    );
    var bekleyen = await vt.rezervasyonlar(durum: RezervasyonDurumu.beklemede);
    expect(bekleyen.single.sahaAdi, saha.ad);

    await vt.durumGuncelle(rez.id!, RezervasyonDurumu.onaylandi);
    bekleyen = await vt.rezervasyonlar(durum: RezervasyonDurumu.beklemede);
    expect(bekleyen, isEmpty);
    expect(await vt.doluSaatler(saha.id!, '2026-12-25'), {18});
  });

  test('saha silinince yalnizca kendi rezervasyonlari silinir', () async {
    final [silinecek, kalan, ...] = await vt.sahalar();
    for (final s in [silinecek, kalan]) {
      await vt.rezervasyonOlustur(
        sahaId: s.id!, tarih: '2026-12-25', saat: 20,
        adSoyad: 'Ali Veli', telefon: '5321234567',
      );
    }
    await vt.sahaSil(silinecek.id!);
    expect((await vt.sahalar(sadeceAktif: false)).map((s) => s.id),
        isNot(contains(silinecek.id)));
    expect(await vt.rezervasyonSayisi(silinecek.id!), 0);
    expect(await vt.rezervasyonSayisi(kalan.id!), 1);
  });

  test('gece yarisini gecen saha ertesi gun saatlerini de sunar', () {
    const gece = Saha(ad: 'Gece', saatlikUcret: 1, acilisSaati: 22, kapanisSaati: 2);
    expect(gece.saatler, [22, 23, 24, 25]);
    const normal = Saha(ad: 'Normal', saatlikUcret: 1, acilisSaati: 22, kapanisSaati: 24);
    expect(normal.saatler, [22, 23]);
  });

  test('gece yarisindan sonraki saat gercek takvim gunuyle gosterilir', () {
    expect(tarihGoster('2026-12-31', 23), '31.12.2026');
    expect(tarihGoster('2026-12-31', 25), '01.01.2027');
    expect(saatAraligiGoster(23), '23:00 - 00:00');
    expect(saatAraligiGoster(25), '01:00 - 02:00');
  });

  test('onaylanan rezervasyon iptal edilince saat bosalir', () async {
    final saha = (await vt.sahalar()).first;
    final rez = await vt.rezervasyonOlustur(
      sahaId: saha.id!, tarih: '2026-12-25', saat: 25,
      adSoyad: 'Ali Veli', telefon: '5321234567',
    );
    await vt.durumGuncelle(rez.id!, RezervasyonDurumu.onaylandi);
    expect(await vt.doluSaatler(saha.id!, '2026-12-25'), {25});
    expect((await vt.rezervasyonlar(durum: RezervasyonDurumu.onaylandi)).single.id, rez.id);

    await vt.durumGuncelle(rez.id!, RezervasyonDurumu.iptal);
    expect(await vt.doluSaatler(saha.id!, '2026-12-25'), isEmpty);
    expect(await vt.rezervasyonlar(durum: RezervasyonDurumu.onaylandi), isEmpty);
  });

  test('surum 1 veritabani guncellenir, rezervasyonlar korunur', () async {
    final klasor = await Directory.systemTemp.createTemp('sahaplan_test');
    final yol = '${klasor.path}/eski.db';
    final hazirlik = await Veritabani.ac(yol: yol);
    final saha = (await hazirlik.sahalar()).firstWhere((s) => s.ad == 'Yıldız Halı Saha');
    await hazirlik.rezervasyonOlustur(
      sahaId: saha.id!, tarih: '2026-12-25', saat: 20,
      adSoyad: 'Ali Veli', telefon: '5321234567',
    );
    await hazirlik.kapat();

    // Surum 1'deki hale geri cevir.
    final eski = await openDatabase(yol);
    await eski.update('saha', {'ad': 'Yildiz Hali Saha', 'zemin': 'Suni Cim'},
        where: 'id = ?', whereArgs: [saha.id]);
    await eski.setVersion(1);
    await eski.close();

    final yeni = await Veritabani.ac(yol: yol);
    final sonuc = (await yeni.sahalar()).firstWhere((s) => s.id == saha.id);
    expect(sonuc.ad, 'Yıldız Halı Saha');
    expect(sonuc.zemin, 'Suni Çim');
    expect(await yeni.doluSaatler(saha.id!, '2026-12-25'), {20});
    await yeni.kapat();
    await klasor.delete(recursive: true);
  });

  test('telefon dogrulamasi Django ile ayni kurali uygular', () {
    expect(telefonRegex.hasMatch('5321234567'), isTrue);
    expect(telefonRegex.hasMatch('05321234567'), isTrue);
    expect(telefonRegex.hasMatch('4321234567'), isFalse);
    expect(telefonRegex.hasMatch('532123456'), isFalse);
  });
}
