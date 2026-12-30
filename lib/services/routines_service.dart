import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:gym_hub/constants.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/services/firebase_paths.dart';
import 'package:gym_hub/services/local_database.dart';
import 'package:gym_hub/services/sync_service.dart';

/// Rutina de cada día. SQLite es la fuente local y Firestore la remota.
class RoutinesService {
  static DocumentReference<Map<String, dynamic>> _dayRef(String day) =>
      FirebasePaths.routines(FirebasePaths.uid).doc(day);

  /// Rutina en tiempo real: emite primero lo guardado en SQLite y después
  /// aplica los cambios que lleguen de Firestore.
  static Stream<DayRoutine> watchDay(String day) {
    final uid = FirebasePaths.uid;
    final controller = StreamController<DayRoutine>();
    StreamSubscription<String>? localSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? remoteSub;

    Future<void> emitirLocal() async {
      try {
        final routine =
            await LocalDatabase.getRoutine(uid, day) ?? DayRoutine(name: day);
        if (!controller.isClosed) controller.add(routine);
      } catch (e) {
        if (!controller.isClosed) controller.addError(e);
      }
    }

    controller.onListen = () {
      unawaited(emitirLocal());
      localSub = LocalDatabase.changes
          .where((tabla) => tabla == 'routines')
          .listen((_) => unawaited(emitirLocal()));

      remoteSub = _dayRef(day).snapshots().listen(
        (snap) async {
          try {
            // No pisar cambios hechos sin conexión que aún no se enviaron.
            if (await LocalDatabase.isRoutinePending(uid, day)) return;

            // Un documento inexistente en caché no significa que no exista
            // en el servidor; se conserva lo que ya hay en SQLite.
            if (!snap.exists && snap.metadata.isFromCache) return;

            final routine = snap.exists
                ? DayRoutine.fromJson(snap.data()!)
                : DayRoutine(name: day);
            await LocalDatabase.saveRoutine(
              uid: uid,
              day: day,
              routine: routine,
              pending: false,
            );
            if (!snap.metadata.isFromCache) {
              unawaited(SyncService.pushPending());
            }
          } catch (e) {
            debugPrint('No se pudo guardar la rutina en SQLite: $e');
          }
        },
        onError: (Object e) {
          // Sin conexión se sigue usando la copia local.
          debugPrint('Firestore rutina: $e');
        },
      );
    };

    controller.onCancel = () async {
      await localSub?.cancel();
      await remoteSub?.cancel();
    };

    return controller.stream;
  }

  /// Lectura puntual: primero SQLite, después Firestore si no hay copia local.
  static Future<DayRoutine> getDay(String day) async {
    final uid = FirebasePaths.uid;
    final local = await LocalDatabase.getRoutine(uid, day);
    if (local != null) return local;

    try {
      final snap = await _dayRef(day).get();
      if (snap.exists) {
        final routine = DayRoutine.fromJson(snap.data()!);
        await LocalDatabase.saveRoutine(
          uid: uid,
          day: day,
          routine: routine,
          pending: false,
        );
        return routine;
      }
    } catch (e) {
      debugPrint('No se pudo leer la rutina remota: $e');
    }

    return DayRoutine(name: day);
  }

  /// Agrega un ejercicio localmente y lo encola para Firestore.
  static Future<void> addExercise(String day, RoutineExercise exercise) async {
    final uid = FirebasePaths.uid;
    final toAdd = exercise.id.isEmpty
        ? RoutineExercise(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name: exercise.name,
            series: exercise.series,
            reps: exercise.reps,
            durationSeconds: exercise.durationSeconds,
            image: exercise.image,
          )
        : exercise;

    await LocalDatabase.addExercise(uid, day, toAdd);
    unawaited(SyncService.pushPending());
  }

  /// Reemplaza el ejercicio en la posición indicada (mantiene su id).
  static Future<void> updateExercise(
    String day,
    int index,
    RoutineExercise exercise,
  ) async {
    final uid = FirebasePaths.uid;
    await LocalDatabase.updateExercise(uid, day, index, exercise);
    unawaited(SyncService.pushPending());
  }

  static Future<void> moveExercise(
    String day,
    int from,
    int to,
    List<String> expectedOrder,
  ) async {
    await LocalDatabase.moveExercise(
      FirebasePaths.uid,
      day,
      from,
      to,
      expectedOrder,
    );
    unawaited(SyncService.pushPending());
  }

  /// Elimina el ejercicio en la posición indicada.
  static Future<void> removeExercise(String day, int index) async {
    final uid = FirebasePaths.uid;
    await LocalDatabase.removeExercise(uid, day, index);
    unawaited(SyncService.pushPending());
  }

  /// Copia los ejercicios de [sourceDay] a los días de [targetDays].
  ///
  /// Reemplaza la rutina de cada destino y lo marca como día de entrenamiento.
  static Future<void> copyRoutineToDays({
    required String sourceDay,
    required Iterable<String> targetDays,
  }) async {
    final uid = FirebasePaths.uid;
    final source = await getDay(sourceDay);
    if (source.exercises.isEmpty) return;

    final destinos = targetDays
        .where((day) => day != sourceDay && kDiasSemana.contains(day))
        .toSet();
    if (destinos.isEmpty) return;

    for (final day in destinos) {
      await LocalDatabase.saveRoutine(
        uid: uid,
        day: day,
        routine: DayRoutine(name: day, exercises: source.exercises),
        pending: true,
      );
    }
    unawaited(SyncService.pushPending());
  }

  /// Marca o desmarca el día como día de descanso.
  static Future<void> setRestDay(String day, bool isRestDay) async {
    final uid = FirebasePaths.uid;
    await LocalDatabase.setRestDay(uid, day, isRestDay);
    unawaited(SyncService.pushPending());
  }
}
