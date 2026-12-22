import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaplan_mobil/data/veritabani.dart';
import 'package:sahaplan_mobil/main.dart';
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
}
