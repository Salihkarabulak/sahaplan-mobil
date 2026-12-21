// Platforma gore dogru SQLite surucusunu secer:
// - Android / iOS: sqflite'in kendi surucusu
// - Windows / Linux / macOS: sqflite_common_ffi
// - Web (Chrome): sqflite_common_ffi_web
export 'db_fabrika_io.dart' if (dart.library.js_interop) 'db_fabrika_web.dart';
