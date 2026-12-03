import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:gym_hub/constants.dart';
import 'package:gym_hub/services/firebase_paths.dart';
import 'package:gym_hub/services/local_database.dart';
import 'package:gym_hub/services/sync_service.dart';

/// Historial de ejercicios completados por día.
///
/// Se guarda en SQLite para poder consultarse y editarse sin conexión, y se
/// sincroniza con Firestore cuando hay internet.
class HistoryService {
  static String _dayNameFor(String date) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return date;
    return kDiasSemana[parsed.weekday - 1];
  }

  /// IDs de los ejercicios completados en una fecha, en tiempo real.
  static Stream<Set<String>> watchDay(DateTime date) {
    final uid = FirebasePaths.uid;
    final key = FirebasePaths.dateKey(date);
    final dayName = kDiasSemana[date.weekday - 1];
    final controller = StreamController<Set<String>>();
    StreamSubscription<String>? localSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? remoteSub;

    Future<void> emitirLocal() async {
      try {
        final completed =
            await LocalDatabase.getCompleted(uid, key) ?? const <String>{};
        if (!controller.isClosed) controller.add(completed);
      } catch (e) {
        if (!controller.isClosed) controller.addError(e);
      }
    }

    controller.onListen = () {
      unawaited(emitirLocal());
      localSub = LocalDatabase.changes
          .where((tabla) => tabla == 'history')
          .listen((_) => unawaited(emitirLocal()));

      remoteSub = FirebasePaths.history(uid)
          .doc(key)
          .snapshots()
          .listen(
            (snap) async {
              try {
                if (await LocalDatabase.isHistoryPending(uid, key)) return;
                if (!snap.exists && snap.metadata.isFromCache) return;

                final datos = snap.data();
                await LocalDatabase.saveHistory(
                  uid: uid,
                  date: key,
                  dayName: datos?['dayName'] as String? ?? dayName,
                  completed: (datos?['completed'] as List? ?? const [])
                      .cast<String>(),
                  pending: false,
                );
                if (!snap.metadata.isFromCache) {
                  unawaited(SyncService.pushPending());
                }
              } catch (e) {
                debugPrint('No se pudo guardar el historial en SQLite: $e');
              }
            },
            onError: (Object e) {
              debugPrint('Firestore historial: $e');
            },
          );
    };

    controller.onCancel = () async {
      await localSub?.cancel();
      await remoteSub?.cancel();
    };

    return controller.stream;
  }

  /// Guarda (o quita) un ejercicio completado en la fecha indicada.
  ///
  /// El cambio queda visible al instante porque se escribe en SQLite; si no
  /// hay internet se enviará a Firestore en la próxima sincronización.
  static Future<void> setExerciseCompleted({
    required DateTime date,
    required String dayName,
    required String exerciseId,
    required bool completed,
  }) async {
    await LocalDatabase.setCompleted(
      uid: FirebasePaths.uid,
      date: FirebasePaths.dateKey(date),
      dayName: dayName,
      exerciseId: exerciseId,
      completed: completed,
    );
    unawaited(SyncService.pushPending());
  }

  /// Descarga el historial de un mes y lo guarda en SQLite.
  static Future<void> pullMonth(DateTime month) async {
    final uid = FirebasePaths.uid;
    final from = FirebasePaths.dateKey(DateTime(month.year, month.month));
    final to = FirebasePaths.dateKey(DateTime(month.year, month.month + 1));

    try {
      final snapshot = await FirebasePaths.history(uid)
          .where('date', isGreaterThanOrEqualTo: from)
          .where('date', isLessThan: to)
          .get();

      for (final doc in snapshot.docs) {
        if (await LocalDatabase.isHistoryPending(uid, doc.id)) continue;
        final datos = doc.data();
        await LocalDatabase.saveHistory(
          uid: uid,
          date: doc.id,
          dayName: datos['dayName'] as String? ?? _dayNameFor(doc.id),
          completed: (datos['completed'] as List? ?? const []).cast<String>(),
          pending: false,
        );
      }
    } catch (e) {
      // Sin conexión se mantiene el historial que ya está en SQLite.
      debugPrint('No se pudo descargar el historial del mes: $e');
    }
  }
}
