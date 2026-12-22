import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaplan_mobil/data/veritabani.dart';
import 'package:sahaplan_mobil/main.dart';
import 'package:sahaplan_mobil/utils/tarih.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('ana ekran sahalari listeler, sahaya girince saatler gorunur',
      (tester) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('Merkez Spor Tesisi'), findsOneWidget);
    expect(find.text('Sahil Açık Saha'), findsOneWidget);
    expect(find.text('Yıldız Halı Saha'), findsOneWidget);

    await tester.tap(find.text('Yıldız Halı Saha'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('22:00'), findsOneWidget); // son saat dilimi (kapanis 23)
    expect(find.text('Boş'), findsOneWidget);
  });

  testWidgets('yanlis PIN ile yonetim paneline girilemez', (tester) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await tester.tap(find.byTooltip('Yönetici Girişi'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '0000');
    await tester.tap(find.text('Giriş'));
    await tester.pumpAndSettle();

    expect(find.text('PIN hatalı'), findsOneWidget);
    expect(find.text('Talepler'), findsNothing);
  });

  testWidgets('yoneticinin ekledigi saha ana ekranda gorunur', (tester) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await tester.tap(find.byTooltip('Yönetici Girişi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('Giriş'));
    await tester.pump(const Duration(seconds: 1));
    await bekle();
    await tester.tap(find.text('Sahalar'));
    await tester.pump(const Duration(seconds: 1));
    await bekle();
    await tester.tap(find.text('Saha Ekle'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Saha Adı'), 'Deneme Sahası');
    await tester.enterText(find.widgetWithText(TextFormField, 'Saatlik Ücret'), '1000');
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await bekle();
    await bekle();
    expect(find.text('Deneme Sahası'), findsOneWidget); // yonetim listesi

    await tester.pageBack();
    await bekle();
    await bekle();
    expect(find.text('Yönetim'), findsNothing);
    expect(find.text('Deneme Sahası'), findsOneWidget); // ana ekran
  });

  testWidgets('saha silme onay ister, onaylaninca listelerden kalkar',
      (tester) async {
    final vt = (await tester.runAsync(
      () => Veritabani.ac(yol: inMemoryDatabasePath),
    ))!;
    addTearDown(() => tester.runAsync(vt.kapat));

    Future<void> bekle() async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      }
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await tester.tap(find.byTooltip('Yönetici Girişi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('Giriş'));
    await bekle();
    await tester.tap(find.text('Sahalar'));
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

    await tester.pageBack();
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
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      }
      await tester.pumpAndSettle();
    }

    Future<void> yonetimeGir() async {
      await tester.tap(find.byTooltip('Yönetici Girişi'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '1234');
      await tester.tap(find.text('Giriş'));
      await bekle();
    }

    Future<void> saatSec(String etiket, String saat, {required double kaydir}) async {
      final alan = find.widgetWithText(DropdownButtonFormField<int>, etiket);
      await tester.ensureVisible(alan);
      await tester.tap(alan);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(saat), kaydir,
          scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(saat).last);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await yonetimeGir();
    await tester.tap(find.text('Sahalar'));
    await bekle();
    await tester.tap(find.text('Saha Ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Saha Adı'), 'Gece Sahası');
    await tester.enterText(find.widgetWithText(TextFormField, 'Saatlik Ücret'), '1000');
    await saatSec('Açılış', '20:00', kaydir: 60);
    await saatSec('Kapanış', '03:00', kaydir: -60);
    expect(find.text('Kapanış: ertesi gün 03:00'), findsOneWidget);
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.tap(find.text('Kaydet'));
    await bekle();
    await tester.pageBack();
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
    final zaman = '${tarihGoster(tarihAnahtari(yarin), 26)} · 02:00 - 03:00';
    expect(find.text(zaman), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Ad Soyad'), 'Ali Veli');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Telefon (5xx xxx xx xx)'), '5321234567');
    await tester.tap(find.text('Talep Gönder'));
    await bekle();
    await tester.tap(find.text('Tamam'));
    await bekle();
    await tester.pageBack();
    await bekle();

    // Onayla, Onaylananlar sekmesinde gor, iptal et.
    await yonetimeGir();
    expect(find.textContaining(zaman), findsOneWidget);
    await tester.tap(find.byTooltip('Onayla'));
    await bekle();
    expect(find.text('Bekleyen talep yok.'), findsOneWidget);
    await tester.tap(find.text('Onaylananlar'));
    await bekle();
    expect(find.textContaining(zaman), findsOneWidget);
    await tester.tap(find.byTooltip('Rezervasyonu İptal Et'));
    await bekle();
    await tester.tap(find.text('İptal Et'));
    await bekle();
    expect(find.text('Onaylanmış rezervasyon yok.'), findsOneWidget);
    final dolu = await tester.runAsync(() => vt.doluSaatler(1, tarihAnahtari(yarin)));
    expect(dolu, isEmpty);
  });

  testWidgets('saha duzenlenir, form eski bilgilerle dolu gelir', (tester) async {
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
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      }
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(SahaPlanUygulamasi(vt: vt));
    await bekle();
    await tester.tap(find.byTooltip('Yönetici Girişi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('Giriş'));
    await bekle();
    await tester.tap(find.text('Sahalar'));
    await bekle();
    await tester.tap(find.descendant(
      of: find.widgetWithText(SwitchListTile, 'Yıldız Halı Saha'),
      matching: find.byTooltip('Sahayı Düzenle'),
    ));
    await bekle();

    final ad = find.widgetWithText(TextFormField, 'Saha Adı');
    final ucret = find.widgetWithText(TextFormField, 'Saatlik Ücret');
    expect(find.descendant(of: ad, matching: find.text('Yıldız Halı Saha')), findsOneWidget);
    expect(find.descendant(of: ucret, matching: find.text('1200')), findsOneWidget);

    // Baska sahanin adi kabul edilmez.
    await tester.enterText(ad, 'Merkez Spor Tesisi');
    await tester.tap(find.text('Kaydet'));
    await bekle();
    expect(find.text('Sahayı Düzenle'), findsOneWidget);

    await tester.enterText(ad, 'Yıldız Arena');
    await tester.enterText(ucret, '1350');
    await tester.tap(find.text('Kaydet'));
    await bekle();
    await tester.pageBack();
    await bekle();
    expect(find.text('Yıldız Arena'), findsOneWidget);
    expect(find.textContaining('1350 TL'), findsOneWidget);
    expect(find.text('Yıldız Halı Saha'), findsNothing);
  });
}
