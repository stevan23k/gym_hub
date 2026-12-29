import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// En web `sqflite` no tiene plugin nativo: usa SQLite compilado a WebAssembly
/// y guarda la base en IndexedDB. Requiere `sqlite3.wasm` y `sqflite_sw.js`
/// junto a `index.html` (los genera `dart run sqflite_common_ffi_web:setup`).
void configureDatabaseFactory() {
  databaseFactory = databaseFactoryFfiWeb;
}
