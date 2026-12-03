import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:gym_hub/services/firebase_paths.dart';
import 'package:gym_hub/services/local_database.dart';

/// Racha de días consecutivos con al menos un ejercicio completado.
class StreakService {
  /// La racha se calcula con el historial guardado en SQLite y se actualiza
  /// automáticamente cuando cambia.
  static Stream<int> watchStreak() {
    final uid = FirebasePaths.uid;
    final controller = StreamController<int>();
    StreamSubscription<String>? localSub;

    Future<void> emitir() async {
      try {
        final dias = await LocalDatabase.completedDates(uid);
        if (!controller.isClosed) controller.add(calcular(dias));
      } catch (e) {
        if (!controller.isClosed) controller.addError(e);
        debugPrint('No se pudo calcular la racha: $e');
      }
    }

    controller.onListen = () {
      unawaited(emitir());
      localSub = LocalDatabase.changes
          .where((tabla) => tabla == 'history')
          .listen((_) => unawaited(emitir()));
    };
    controller.onCancel = () async {
      await localSub?.cancel();
    };

    return controller.stream;
  }

  /// Calcula la racha a partir de las claves de fecha "yyyy-MM-dd".
  /// Extraído para poder probarlo sin Firestore.
  static int calcular(Set<String> diasEntrenados, {DateTime? ahora}) {
    final hoy = ahora ?? DateTime.now();
    final inicio = DateTime(hoy.year, hoy.month, hoy.day);

    var cursor = diasEntrenados.contains(FirebasePaths.dateKey(inicio))
        ? inicio
        : inicio.subtract(const Duration(days: 1));

    var racha = 0;
    while (diasEntrenados.contains(FirebasePaths.dateKey(cursor))) {
      racha++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return racha;
  }
}
