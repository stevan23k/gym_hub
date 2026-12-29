import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:gym_hub/constants.dart';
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
        final descanso = await LocalDatabase.restDayNames(uid);
        if (!controller.isClosed) {
          controller.add(calcular(dias, diasDescanso: descanso));
        }
      } catch (e) {
        if (!controller.isClosed) controller.addError(e);
        debugPrint('No se pudo calcular la racha: $e');
      }
    }

    controller.onListen = () {
      unawaited(emitir());
      localSub = LocalDatabase.changes
          .where((tabla) => tabla == 'history' || tabla == 'routines')
          .listen((_) => unawaited(emitir()));
    };
    controller.onCancel = () async {
      await localSub?.cancel();
    };

    return controller.stream;
  }

  /// Calcula la racha a partir de las claves de fecha "yyyy-MM-dd".
  /// Los días marcados como descanso no rompen la racha: se saltan.
  /// Extraído para poder probarlo sin Firestore.
  static int calcular(
    Set<String> diasEntrenados, {
    DateTime? ahora,
    Set<String> diasDescanso = const {},
  }) {
    final hoy = ahora ?? DateTime.now();
    var cursor = DateTime(hoy.year, hoy.month, hoy.day);

    // Si hoy no cuenta (ni entrenado ni descanso), empieza desde ayer.
    if (!_cuenta(diasEntrenados, diasDescanso, cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var racha = 0;
    // Límite de seguridad para evitar bucles infinitos en configuraciones raras.
    for (
      var i = 0;
      i < 3660 && _cuenta(diasEntrenados, diasDescanso, cursor);
      i++
    ) {
      if (diasEntrenados.contains(FirebasePaths.dateKey(cursor))) {
        racha++;
      }
      // Día de descanso: no suma ni rompe, solo se salta.
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return racha;
  }

  static bool _cuenta(
    Set<String> diasEntrenados,
    Set<String> diasDescanso,
    DateTime dia,
  ) {
    final key = FirebasePaths.dateKey(dia);
    if (diasEntrenados.contains(key)) return true;
    final nombreDia = kDiasSemana[dia.weekday - 1];
    return diasDescanso.contains(nombreDia);
  }
}
