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
}
