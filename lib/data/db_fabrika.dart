// Platforma gore dogru SQLite surucusunu secer:
// - Android / iOS: sqflite'in kendi surucusu
// - Windows / Linux / macOS: sqflite_common_ffi
// - Web (Chrome): sqflite_common_ffi_web
// Derleme hangi platformdaysa yalnizca ilgili dosya ice aktarilir.
export 'db_fabrika_io.dart' if (dart.library.js_interop) 'db_fabrika_web.dart';
