import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Web (Chrome) icin: veritabani tarayicida (IndexedDB) saklanir.
/// web/sqlite3.wasm dosyasi gerekir.
void veritabaniSurucusunuAyarla() {
  databaseFactory = databaseFactoryFfiWebNoWebWorker;
}
