// Ekran akislarinin testleri. Gercek telefon yerine bellek ici SQLite kullanilir.
// Giris, Rezervasyonlarim ve yonetici onayi bu dosyada denenir.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaplan_mobil/data/veritabani.dart';
import 'package:sahaplan_mobil/main.dart';
import 'package:sahaplan_mobil/utils/tarih.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Alt menudeki basliga dokunur. Ayni yazi sayfa basliginda da olabilir.
Future<void> menuyeDokun(WidgetTester tester, String baslik) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(baslik),
    ),
  );
  await tester.pumpAndSettle();
}

/// Hesap sekmesinden cikar. Girissiz menu yeniden gorunur.
Future<void> cikisYap(WidgetTester tester) async {
  await menuyeDokun(tester, 'Hesap');
  await tester.tap(find.widgetWithText(FilledButton, 'Çıkış'));
  await tester.pumpAndSettle();
}

/// Musteri hesabiyla giris yapar. Basarili giristen sonra Sahalar sekmesi acilir.
Future<void> musteriOlarakGir(
  WidgetTester tester,
  Future<void> Function() bekle,
  String kullaniciAdi,
) async {
  await menuyeDokun(tester, 'Giriş');
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Kullanıcı Adı'),
    kullaniciAdi,
  );
  await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), '1234');
  await tester.tap(find.widgetWithText(FilledButton, 'Giriş'));
  await bekle();
}

/// Yonetici hesabiyla giris yapar. Oturum aciksa Talepler zaten menudededir.
Future<void> yoneticiOlarakGir(
  WidgetTester tester,
  Future<void> Function() bekle,
) async {
  final talepler = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text('Talepler'),
  );
  if (talepler.evaluate().isNotEmpty) return;
  await menuyeDokun(tester, 'Giriş');
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Kullanıcı Adı'),
    'admin',
  );
  await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), '1234');
  await tester.tap(find.widgetWithText(FilledButton, 'Giriş'));
  await bekle();
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('ana ekran sahalari listeler, sahaya girince saatler gorunur', (
    tester,
  ) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Merkez Spor Tesisi'), findsOneWidget);
    expect(find.text('Sahil Açık Saha'), findsOneWidget);
    expect(find.text('Yıldız Halı Saha'), findsOneWidget);

    await tester.tap(find.text('Yıldız Halı Saha'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(find.text('22:00'), findsOneWidget); // son saat dilimi (kapanis 23)
    expect(find.text('Boş'), findsOneWidget);
  });

  testWidgets('yanlis sifre ile yonetim paneline girilemez', (tester) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await menuyeDokun(tester, 'Giriş');

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kullanıcı Adı'),
      'admin',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), '0000');
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş'));
    await tester.pumpAndSettle();

    expect(find.text('Kullanıcı adı veya şifre hatalı'), findsOneWidget);
    expect(find.text('Talepler'), findsNothing);
  });

  testWidgets('yoneticinin ekledigi saha ana ekranda gorunur', (tester) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await yoneticiOlarakGir(tester, bekle);
    await menuyeDokun(tester, 'Sahalar');
    await bekle();
    await tester.tap(find.text('Saha Ekle'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Saha Adı'),
      'Deneme Sahası',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Saatlik Ücret'),
      '1000',
    );
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await bekle();
    await bekle();
    expect(find.text('Deneme Sahası'), findsOneWidget); // yonetim listesi

    await cikisYap(tester);
    await bekle();
    expect(find.text('Deneme Sahası'), findsOneWidget); // ana ekran
  });

  testWidgets('saha silme onay ister, onaylaninca listelerden kalkar', (
    tester,
  ) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await yoneticiOlarakGir(tester, bekle);
    await menuyeDokun(tester, 'Sahalar');
    await bekle();

    final silDugmesi = find.descendant(
      of: find.widgetWithText(SwitchListTile, 'Yıldız Halı Saha'),
      matching: find.byTooltip('Sahayı Sil'),
    );
    await tester.tap(silDugmesi);
    await bekle();
    await tester.tap(find.text('Vazgeç'));
    await bekle();
    expect(find.text('Yıldız Halı Saha'), findsOneWidget);

    await tester.tap(silDugmesi);
    await bekle();
    await tester.tap(find.text('Sil'));
    await bekle();
    expect(find.text('Yıldız Halı Saha'), findsNothing);

    await cikisYap(tester);
    await bekle();
    expect(find.text('Merkez Spor Tesisi'), findsOneWidget);
    expect(find.text('Yıldız Halı Saha'), findsNothing);
  });

  testWidgets('gece kapanan saha: talep, onay ve iptal akisi', (tester) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath, ornekVeri: false),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pumpAndSettle();
    }

    Future<void> yonetimeGir() => yoneticiOlarakGir(tester, bekle);

    Future<void> saatSec(
      String etiket,
      String saat, {
      required double kaydir,
    }) async {
      final alan = find.widgetWithText(DropdownButtonFormField<int>, etiket);
      await tester.ensureVisible(alan);
      await tester.tap(alan);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(saat),
        kaydir,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(saat).last);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await yonetimeGir();
    await menuyeDokun(tester, 'Sahalar');
    await bekle();
    await tester.tap(find.text('Saha Ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Saha Adı'),
      'Gece Sahası',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Saatlik Ücret'),
      '1000',
    );
    await saatSec('Açılış', '20:00', kaydir: 60);
    await saatSec('Kapanış', '03:00', kaydir: -60);
    expect(find.text('Kapanış: ertesi gün 03:00'), findsOneWidget);
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.tap(find.text('Kaydet'));
    await bekle();
    await cikisYap(tester);
    await bekle();

    // Yarinin takviminden gece 02:00 icin talep olustur.
    final yarin = bugun().add(const Duration(days: 1));
    final gunEtiketi = '${gunKisaAdi(yarin)} ${yarin.day}';
    await tester.tap(find.text('Gece Sahası'));
    await bekle();
    await tester.tap(find.text(gunEtiketi));
    await bekle();
    expect(find.text('ertesi gün'), findsNWidgets(3)); // 00, 01, 02
    await tester.tap(find.text('02:00'));
    await bekle();
    // Girissiz talep formu acilmaz; once musteri kaydi istenir.
    expect(find.text('Kayıt Ol'), findsOneWidget);
    await tester.tap(find.text('Kayıt Ol'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kullanıcı Adı'),
      'ali',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), '1234');
    await tester.tap(find.text('Kayıt Ol ve Giriş'));
    await bekle();
    final zaman = '${tarihGoster(tarihAnahtari(yarin), 26)} · 02:00 - 03:00';
    expect(find.text(zaman), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ad Soyad'),
      'Ali Veli',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Telefon (5xx xxx xx xx)'),
      '5321234567',
    );
    await tester.tap(find.text('Talep Gönder'));
    await bekle();
    expect(
      find.text('Talebiniz alındı, Rezervasyonlarım’dan takip edebilirsiniz.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tamam'));
    await bekle();
    await tester.pageBack();
    await bekle();
    await cikisYap(tester);
    await bekle();

    // Onayla, Onaylananlar sekmesinde gor, iptal et.
    await yonetimeGir();
    expect(find.textContaining(zaman), findsOneWidget);
    await tester.tap(find.byTooltip('Onayla'));
    await bekle();
    expect(find.text('Bekleyen talep yok.'), findsOneWidget);
    await menuyeDokun(tester, 'Onaylananlar');
    await bekle();
    expect(find.textContaining(zaman), findsOneWidget);
    await tester.tap(find.byTooltip('Rezervasyonu İptal Et'));
    await bekle();
    await tester.tap(find.text('İptal Et'));
    await bekle();
    expect(find.text('Onaylanmış rezervasyon yok.'), findsOneWidget);
    final dolu = await tester.runAsync(
      () => vt.doluSaatler(1, tarihAnahtari(yarin)),
    );
    expect(dolu, isEmpty);
  });

  testWidgets('yanlis sifre giris vermez, dogru kayit oturum acar', (
    tester,
  ) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }

    await tester.runAsync(
      () => vt.musteriKaydet(kullaniciAdi: 'ali', sifre: '1234'),
    );
    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await menuyeDokun(tester, 'Giriş');

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kullanıcı Adı'),
      'ali',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), '0000');
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş'));
    await bekle();
    expect(find.text('Kullanıcı adı veya şifre hatalı'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), '1234');
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş'));
    await bekle();
    expect(find.text('Talepler'), findsNothing);
    await menuyeDokun(tester, 'Hesap');
    expect(find.text('ali'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Çıkış'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Giriş'),
      ),
      findsOneWidget,
    );
    expect(find.text('ali'), findsNothing);
  });

  testWidgets('musteri rezervasyonunu listede gorur ve iptal eder', (
    tester,
  ) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pumpAndSettle();
    }

    final musteri = (await tester.runAsync(
      () => vt.musteriKaydet(kullaniciAdi: 'ali', sifre: '1234'),
    ))!;
    final saha = (await tester.runAsync(() => vt.sahalar()))!.first;
    await tester.runAsync(
      () => vt.rezervasyonOlustur(
        sahaId: saha.id!,
        tarih: '2026-12-25',
        saat: 20,
        adSoyad: 'Ali Veli',
        telefon: '5321234567',
        kullaniciId: musteri.id,
      ),
    );

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await menuyeDokun(tester, 'Giriş');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kullanıcı Adı'),
      'ali',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), '1234');
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş'));
    await bekle();

    await menuyeDokun(tester, 'Rezervasyonlarım');
    await bekle();
    expect(find.text(saha.ad), findsOneWidget);
    expect(find.text('Beklemede'), findsOneWidget);

    await tester.tap(find.text('İptal'));
    await bekle();
    await tester.tap(find.text('İptal Et'));
    await bekle();
    expect(find.text('İptal Edildi'), findsOneWidget);
    expect(find.text('İptal'), findsNothing);
    final dolu = await tester.runAsync(
      () => vt.doluSaatler(saha.id!, '2026-12-25'),
    );
    expect(dolu, isEmpty);
  });

  testWidgets('girissiz bos saate basilinca talep formu acilmaz', (
    tester,
  ) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await tester.tap(find.text('Yıldız Halı Saha'));
    await bekle();

    // Yarin henuz gecmemis bir saat secilir.
    final yarin = bugun().add(const Duration(days: 1));
    await tester.tap(find.text('${gunKisaAdi(yarin)} ${yarin.day}'));
    await bekle();
    await tester.tap(find.text('20:00'));
    await bekle();

    expect(find.text('Kayıt Ol'), findsOneWidget);
    expect(find.text('Talep Gönder'), findsNothing);

    await tester.pageBack();
    await bekle();
    expect(find.text('Talep Gönder'), findsNothing);
    final saha = (await tester.runAsync(() => vt.sahalar()))!.firstWhere(
      (s) => s.ad == 'Yıldız Halı Saha',
    );
    final dolu = await tester.runAsync(
      () => vt.doluSaatler(saha.id!, tarihAnahtari(yarin)),
    );
    expect(dolu, isEmpty);
  });

  testWidgets('musteri yalnizca kendi rezervasyonunu listede gorur', (
    tester,
  ) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pumpAndSettle();
    }

    final ali = (await tester.runAsync(
      () => vt.musteriKaydet(kullaniciAdi: 'ali', sifre: '1234'),
    ))!;
    final ayse = (await tester.runAsync(
      () => vt.musteriKaydet(kullaniciAdi: 'ayse', sifre: '1234'),
    ))!;
    final sahalar = (await tester.runAsync(() => vt.sahalar()))!;
    await tester.runAsync(
      () => vt.rezervasyonOlustur(
        sahaId: sahalar[0].id!,
        tarih: '2026-12-25',
        saat: 20,
        adSoyad: 'Ali Veli',
        telefon: '5321234567',
        kullaniciId: ali.id,
      ),
    );
    await tester.runAsync(
      () => vt.rezervasyonOlustur(
        sahaId: sahalar[1].id!,
        tarih: '2026-12-25',
        saat: 18,
        adSoyad: 'Ayşe Kaya',
        telefon: '5327654321',
        kullaniciId: ayse.id,
      ),
    );

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await musteriOlarakGir(tester, bekle, 'ali');
    await menuyeDokun(tester, 'Rezervasyonlarım');
    await bekle();
    expect(find.text('Ali Veli · 5321234567'), findsOneWidget);
    expect(find.text('Ayşe Kaya · 5327654321'), findsNothing);

    await cikisYap(tester);
    await bekle();
    await musteriOlarakGir(tester, bekle, 'ayse');
    await menuyeDokun(tester, 'Rezervasyonlarım');
    await bekle();
    expect(find.text('Ayşe Kaya · 5327654321'), findsOneWidget);
    expect(find.text('Ali Veli · 5321234567'), findsNothing);
  });

  testWidgets('yonetici onaylayinca musteri kartinda durum degisir', (
    tester,
  ) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pumpAndSettle();
    }

    final musteri = (await tester.runAsync(
      () => vt.musteriKaydet(kullaniciAdi: 'ali', sifre: '1234'),
    ))!;
    final saha = (await tester.runAsync(() => vt.sahalar()))!.first;
    await tester.runAsync(
      () => vt.rezervasyonOlustur(
        sahaId: saha.id!,
        tarih: '2026-12-25',
        saat: 20,
        adSoyad: 'Ali Veli',
        telefon: '5321234567',
        kullaniciId: musteri.id,
      ),
    );

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await musteriOlarakGir(tester, bekle, 'ali');
    await menuyeDokun(tester, 'Rezervasyonlarım');
    await bekle();
    expect(find.text('Beklemede'), findsOneWidget);

    await cikisYap(tester);
    await bekle();
    await yoneticiOlarakGir(tester, bekle);
    expect(find.text(saha.ad), findsOneWidget);
    await tester.tap(find.byTooltip('Onayla'));
    await bekle();
    expect(find.text('Bekleyen talep yok.'), findsOneWidget);

    await cikisYap(tester);
    await bekle();
    await musteriOlarakGir(tester, bekle, 'ali');
    await menuyeDokun(tester, 'Rezervasyonlarım');
    await bekle();
    expect(find.text('Onaylandı'), findsOneWidget);
    expect(find.text('Beklemede'), findsNothing);
  });

  testWidgets('saha duzenlenir, form eski bilgilerle dolu gelir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780); // dar telefon
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await yoneticiOlarakGir(tester, bekle);
    await menuyeDokun(tester, 'Sahalar');
    await bekle();
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(SwitchListTile, 'Yıldız Halı Saha'),
        matching: find.byTooltip('Sahayı Düzenle'),
      ),
    );
    await bekle();

    final ad = find.widgetWithText(TextFormField, 'Saha Adı');
    final ucret = find.widgetWithText(TextFormField, 'Saatlik Ücret');
    expect(
      find.descendant(of: ad, matching: find.text('Yıldız Halı Saha')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: ucret, matching: find.text('1200')),
      findsOneWidget,
    );

    // Baska sahanin adi kabul edilmez.
    await tester.enterText(ad, 'Merkez Spor Tesisi');
    await tester.tap(find.text('Kaydet'));
    await bekle();
    expect(find.text('Sahayı Düzenle'), findsOneWidget);

    await tester.enterText(ad, 'Yıldız Arena');
    await tester.enterText(ucret, '1350');
    await tester.tap(find.text('Kaydet'));
    await bekle();
    expect(find.text('Yıldız Arena'), findsOneWidget);
    expect(find.textContaining('1350 TL'), findsOneWidget);
    expect(find.text('Yıldız Halı Saha'), findsNothing);
  });
}
