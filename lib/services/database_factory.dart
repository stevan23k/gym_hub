/// Configura la base de datos local según la plataforma.
///
/// En web no existe el plugin nativo de `sqflite`, así que se usa la
/// implementación en WebAssembly (con persistencia en IndexedDB). En Android,
/// iOS y macOS el plugin registra su factory automáticamente, por lo que no
/// hace falta hacer nada.
library;

export 'database_factory_stub.dart'
    if (dart.library.js_interop) 'database_factory_web.dart';
