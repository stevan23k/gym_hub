import 'dart:async';
import 'dart:convert';

import 'package:gym_hub/models/day.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Rutina guardada en SQLite que aún no se ha enviado a Firestore.
class PendingRoutine {
  const PendingRoutine({
    required this.day,
    required this.routine,
    required this.updatedAt,
  });

  final String day;
  final DayRoutine routine;
  final int updatedAt;
}

/// Historial guardado en SQLite.
class LocalHistoryEntry {
  const LocalHistoryEntry({
    required this.date,
    required this.dayName,
    required this.completed,
    required this.updatedAt,
  });

  final String date;
  final String dayName;
  final Set<String> completed;
  final int updatedAt;
}

/// Base de datos local usada cuando no hay conexión a internet.
///
/// Firestore sigue siendo la fuente remota, pero la app lee y escribe primero
/// aquí. Las filas con [pending] en 1 se sincronizan al recuperar la conexión.
class LocalDatabase {
  LocalDatabase._();

  static const _nombreArchivo = 'gym_hub.db';
  static const _version = 2;

  static Database? _db;
  static Future<Database>? _abriendo;
  static int _esquemaVerificado = 0;
  static final _cambios = StreamController<String>.broadcast();

  /// Notifica el nombre de la tabla ('routines' o 'history') que cambió.
  static Stream<String> get changes => _cambios.stream;

  static Future<Database> get database {
    final actual = _db;
    if (actual != null && actual.isOpen && _esquemaVerificado == _version) {
      return Future.value(actual);
    }
    return _abriendo ??= _abrirOActualizar().whenComplete(() {
      _abriendo = null;
    });
  }

  static Future<Database> _abrirOActualizar() async {
    final actual = _db;
    if (actual != null && actual.isOpen) {
      await _asegurarEsquema(actual);
      if (await actual.getVersion() < _version) {
        await actual.setVersion(_version);
      }
      _esquemaVerificado = _version;
      return actual;
    }

    final ruta = p.join(await getDatabasesPath(), _nombreArchivo);
    final db = await openDatabase(
      ruta,
      version: _version,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE routines (
            uid TEXT NOT NULL,
            day TEXT NOT NULL,
            name TEXT NOT NULL,
            exercises TEXT NOT NULL,
            is_rest INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL,
            pending INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (uid, day)
          )
        ''');
        await db.execute('''
          CREATE TABLE history (
            uid TEXT NOT NULL,
            date TEXT NOT NULL,
            day_name TEXT NOT NULL,
            completed TEXT NOT NULL,
            updated_at INTEGER NOT NULL,
            pending INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (uid, date)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _asegurarEsquema(db);
        }
      },
      onOpen: (db) async {
        await _asegurarEsquema(db);
      },
    );
    _db = db;
    _esquemaVerificado = _version;
    return db;
  }

  static Future<void> _asegurarEsquema(DatabaseExecutor db) async {
    final columnas = await db.rawQuery('PRAGMA table_info(routines)');
    if (columnas.isEmpty) return;
    final tieneIsRest = columnas.any((col) => col['name'] == 'is_rest');
    if (!tieneIsRest) {
      await db.execute(
        'ALTER TABLE routines ADD COLUMN is_rest INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  static Future<void> init() async {
    await database;
  }

  static void _notificar(String tabla) {
    if (!_cambios.isClosed) _cambios.add(tabla);
  }

  // ---------------------------------------------------------------------------
  // Rutinas
  // ---------------------------------------------------------------------------

  static DayRoutine _rutinaDesdeFila(Map<String, Object?> fila) {
    final ejercicios = jsonDecode(fila['exercises'] as String) as List<dynamic>;
    final isRest = fila['is_rest'];
    return DayRoutine(
      name: fila['name'] as String,
      isRestDay: isRest == 1 || isRest == true,
      exercises: ejercicios
          .map(
            (e) =>
                RoutineExercise.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );
  }

  static Map<String, Object?> _valoresRutina(
    String uid,
    String day,
    DayRoutine routine, {
    required bool pending,
  }) {
    return {
      'uid': uid,
      'day': day,
      'name': routine.name,
      'exercises': jsonEncode(
        routine.exercises.map((e) => e.toJson()).toList(),
      ),
      'is_rest': routine.isRestDay ? 1 : 0,
      'updated_at': DateTime.now().microsecondsSinceEpoch,
      'pending': pending ? 1 : 0,
    };
  }

  static Future<DayRoutine?> getRoutine(String uid, String day) async {
    final filas = await (await database).query(
      'routines',
      where: 'uid = ? AND day = ?',
      whereArgs: [uid, day],
      limit: 1,
    );
    return filas.isEmpty ? null : _rutinaDesdeFila(filas.first);
  }

  /// Todas las rutinas guardadas, indexadas por nombre de día.
  static Future<Map<String, DayRoutine>> allRoutines(String uid) async {
    final filas = await (await database).query(
      'routines',
      where: 'uid = ?',
      whereArgs: [uid],
    );
    return {
      for (final fila in filas) fila['day'] as String: _rutinaDesdeFila(fila),
    };
  }

  static Future<bool> isRoutinePending(String uid, String day) async {
    final filas = await (await database).query(
      'routines',
      columns: ['pending'],
      where: 'uid = ? AND day = ?',
      whereArgs: [uid, day],
      limit: 1,
    );
    return filas.isNotEmpty && filas.first['pending'] == 1;
  }

  static Future<void> saveRoutine({
    required String uid,
    required String day,
    required DayRoutine routine,
    required bool pending,
  }) async {
    final db = await database;
    var guardada = false;

    await db.transaction((txn) async {
      if (!pending) {
        final filas = await txn.query(
          'routines',
          columns: ['pending'],
          where: 'uid = ? AND day = ?',
          whereArgs: [uid, day],
          limit: 1,
        );
        if (filas.isNotEmpty && filas.first['pending'] == 1) return;
      }

      await txn.insert(
        'routines',
        _valoresRutina(uid, day, routine, pending: pending),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      guardada = true;
    });

    if (guardada) _notificar('routines');
  }

  static Future<DayRoutine> _modificarRutina(
    String uid,
    String day,
    DayRoutine Function(DayRoutine) cambio,
  ) async {
    final db = await database;
    late DayRoutine actualizada;

    await db.transaction((txn) async {
      final filas = await txn.query(
        'routines',
        where: 'uid = ? AND day = ?',
        whereArgs: [uid, day],
        limit: 1,
      );
      final actual = filas.isEmpty
          ? DayRoutine(name: day)
          : _rutinaDesdeFila(filas.first);
      actualizada = cambio(actual);
      await txn.insert(
        'routines',
        _valoresRutina(uid, day, actualizada, pending: true),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });

    _notificar('routines');
    return actualizada;
  }

  static Future<DayRoutine> addExercise(
    String uid,
    String day,
    RoutineExercise exercise,
  ) {
    return _modificarRutina(
      uid,
      day,
      (routine) =>
          routine.copyWith(exercises: [...routine.exercises, exercise]),
    );
  }

  static Future<DayRoutine> updateExercise(
    String uid,
    String day,
    int index,
    RoutineExercise exercise,
  ) {
    return _modificarRutina(uid, day, (routine) {
      if (index < 0 || index >= routine.exercises.length) return routine;
      final ejercicios = [...routine.exercises];
      ejercicios[index] = exercise;
      return routine.copyWith(exercises: ejercicios);
    });
  }

  static Future<DayRoutine> moveExercise(
    String uid,
    String day,
    int from,
    int to,
    List<String> expectedOrder,
  ) {
    return _modificarRutina(
      uid,
      day,
      (routine) => routine.moveExercise(from, to, expectedOrder),
    );
  }

  static Future<DayRoutine> removeExercise(String uid, String day, int index) {
    return _modificarRutina(uid, day, (routine) {
      if (index < 0 || index >= routine.exercises.length) return routine;
      final ejercicios = [...routine.exercises]..removeAt(index);
      return routine.copyWith(exercises: ejercicios);
    });
  }

  static Future<DayRoutine> setRestDay(String uid, String day, bool isRestDay) {
    return _modificarRutina(
      uid,
      day,
      (routine) => routine.copyWith(isRestDay: isRestDay),
    );
  }

  static Future<Map<String, int>> routineTotals(String uid) async {
    final filas = await (await database).query(
      'routines',
      columns: ['day', 'exercises'],
      where: 'uid = ?',
      whereArgs: [uid],
    );
    return {
      for (final fila in filas)
        fila['day'] as String:
            (jsonDecode(fila['exercises'] as String) as List<dynamic>).length,
    };
  }

  /// Nombres de días configurados como descanso (ej. "Domingo").
  static Future<Set<String>> restDayNames(String uid) async {
    final filas = await (await database).query(
      'routines',
      columns: ['day'],
      where: 'uid = ? AND is_rest = 1',
      whereArgs: [uid],
    );
    return {for (final fila in filas) fila['day'] as String};
  }

  static Future<List<PendingRoutine>> pendingRoutines(String uid) async {
    final filas = await (await database).query(
      'routines',
      where: 'uid = ? AND pending = 1',
      whereArgs: [uid],
    );
    return [
      for (final fila in filas)
        PendingRoutine(
          day: fila['day'] as String,
          routine: _rutinaDesdeFila(fila),
          updatedAt: fila['updated_at'] as int,
        ),
    ];
  }

  /// Marca como sincronizada solo si la fila no cambió mientras se enviaba.
  static Future<void> markRoutineSynced(
    String uid,
    String day,
    int updatedAt,
  ) async {
    await (await database).update(
      'routines',
      {'pending': 0},
      where: 'uid = ? AND day = ? AND updated_at = ?',
      whereArgs: [uid, day, updatedAt],
    );
  }

  // ---------------------------------------------------------------------------
  // Historial
  // ---------------------------------------------------------------------------

  static Set<String> _completadosDesdeFila(Map<String, Object?> fila) {
    return (jsonDecode(fila['completed'] as String) as List<dynamic>)
        .cast<String>()
        .toSet();
  }

  static LocalHistoryEntry _historialDesdeFila(Map<String, Object?> fila) {
    return LocalHistoryEntry(
      date: fila['date'] as String,
      dayName: fila['day_name'] as String,
      completed: _completadosDesdeFila(fila),
      updatedAt: fila['updated_at'] as int,
    );
  }

  static Future<Set<String>?> getCompleted(String uid, String date) async {
    final filas = await (await database).query(
      'history',
      where: 'uid = ? AND date = ?',
      whereArgs: [uid, date],
      limit: 1,
    );
    return filas.isEmpty ? null : _completadosDesdeFila(filas.first);
  }

  static Future<bool> isHistoryPending(String uid, String date) async {
    final filas = await (await database).query(
      'history',
      columns: ['pending'],
      where: 'uid = ? AND date = ?',
      whereArgs: [uid, date],
      limit: 1,
    );
    return filas.isNotEmpty && filas.first['pending'] == 1;
  }

  static Future<void> saveHistory({
    required String uid,
    required String date,
    required String dayName,
    required Iterable<String> completed,
    required bool pending,
  }) async {
    final db = await database;
    var guardado = false;

    await db.transaction((txn) async {
      if (!pending) {
        final filas = await txn.query(
          'history',
          columns: ['pending'],
          where: 'uid = ? AND date = ?',
          whereArgs: [uid, date],
          limit: 1,
        );
        if (filas.isNotEmpty && filas.first['pending'] == 1) return;
      }

      await txn.insert('history', {
        'uid': uid,
        'date': date,
        'day_name': dayName,
        'completed': jsonEncode(completed.toList()),
        'updated_at': DateTime.now().microsecondsSinceEpoch,
        'pending': pending ? 1 : 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      guardado = true;
    });

    if (guardado) _notificar('history');
  }

  /// Agrega o quita un ejercicio completado y deja la fila pendiente de envío.
  static Future<void> setCompleted({
    required String uid,
    required String date,
    required String dayName,
    required String exerciseId,
    required bool completed,
  }) async {
    final db = await database;

    await db.transaction((txn) async {
      final filas = await txn.query(
        'history',
        where: 'uid = ? AND date = ?',
        whereArgs: [uid, date],
        limit: 1,
      );
      final ids = filas.isEmpty
          ? <String>{}
          : _completadosDesdeFila(filas.first);

      if (completed) {
        ids.add(exerciseId);
      } else {
        ids.remove(exerciseId);
      }

      await txn.insert('history', {
        'uid': uid,
        'date': date,
        'day_name': dayName,
        'completed': jsonEncode(ids.toList()),
        'updated_at': DateTime.now().microsecondsSinceEpoch,
        'pending': 1,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });

    _notificar('history');
  }

  /// Historial de las fechas dentro de [from, to).
  static Future<Map<String, Set<String>>> historyInRange(
    String uid,
    String from,
    String to,
  ) async {
    final filas = await (await database).query(
      'history',
      where: 'uid = ? AND date >= ? AND date < ?',
      whereArgs: [uid, from, to],
    );
    return {
      for (final fila in filas)
        fila['date'] as String: _completadosDesdeFila(fila),
    };
  }

  /// Historial completo del usuario, ordenado por fecha ascendente.
  static Future<Map<String, Set<String>>> allHistory(String uid) async {
    final filas = await (await database).query(
      'history',
      where: 'uid = ?',
      whereArgs: [uid],
      orderBy: 'date ASC',
    );
    return {
      for (final fila in filas)
        fila['date'] as String: _completadosDesdeFila(fila),
    };
  }

  /// Claves de fecha que tienen al menos un ejercicio completado.
  static Future<Set<String>> completedDates(String uid) async {
    final filas = await (await database).query(
      'history',
      columns: ['date', 'completed'],
      where: 'uid = ?',
      whereArgs: [uid],
    );
    return {
      for (final fila in filas)
        if (_completadosDesdeFila(fila).isNotEmpty) fila['date'] as String,
    };
  }

  static Future<List<LocalHistoryEntry>> pendingHistory(String uid) async {
    final filas = await (await database).query(
      'history',
      where: 'uid = ? AND pending = 1',
      whereArgs: [uid],
    );
    return [for (final fila in filas) _historialDesdeFila(fila)];
  }

  /// Marca como sincronizado solo si la fila no cambió mientras se enviaba.
  static Future<void> markHistorySynced(
    String uid,
    String date,
    int updatedAt,
  ) async {
    await (await database).update(
      'history',
      {'pending': 0},
      where: 'uid = ? AND date = ? AND updated_at = ?',
      whereArgs: [uid, date, updatedAt],
    );
  }
}
