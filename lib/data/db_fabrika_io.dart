import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Mobil disindaki masaustu platformlarda SQLite'i FFI ile acar.
/// Android ve iOS'ta sqflite kendi varsayilan surucusunu kullanir.
void veritabaniSurucusunuAyarla() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  // Android ve iOS'ta sqflite varsayilan surucusu kullanilir.
}
