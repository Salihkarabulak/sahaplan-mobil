import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void veritabaniSurucusunuAyarla() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  // Android ve iOS'ta sqflite varsayilan surucusu kullanilir.
}
