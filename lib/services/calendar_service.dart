import 'dart:async';

import 'package:gym_hub/constants.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/models/day_progress.dart';
import 'package:gym_hub/services/firebase_paths.dart';
import 'package:gym_hub/services/history_service.dart';
import 'package:gym_hub/services/local_database.dart';
import 'package:gym_hub/services/routines_service.dart';

class CalendarService {
  /// Avance en tiempo real de un día de la semana actual.
  ///
  /// Combina la rutina del día (total de ejercicios) con su historial
  /// (ejercicios completados) y vuelve a emitir cuando cambia cualquiera.
  static Stream<DayProgress> watchDay(String dayName) {
    final date = FirebasePaths.dateForDay(dayName);
    final key = FirebasePaths.dateKey(date);
    final controller = StreamController<DayProgress>();
    StreamSubscription<DayRoutine>? routineSub;
    StreamSubscription<Set<String>>? historySub;
    var routine = const <String>[];
    var isRestDay = false;
    Set<String>? completed;

    void emit() {
      if (controller.isClosed || completed == null) return;
      final total = routine.length;
      final done = routine.where(completed!.contains).length;
      controller.add(
        DayProgress(
          date: key,
          completed: total > 0 && done > total ? total : done,
          total: total,
          isRestDay: isRestDay,
        ),
      );
    }

    controller.onListen = () {
      routineSub = RoutinesService.watchDay(dayName).listen((value) {
        routine = value.exercises.map((e) => e.storageId).toList();
        isRestDay = value.isRestDay;
        emit();
      }, onError: controller.addError);
      historySub = HistoryService.watchDay(date).listen((value) {
        completed = value;
        emit();
      }, onError: controller.addError);
    };
    controller.onCancel = () async {
      await routineSub?.cancel();
      await historySub?.cancel();
    };

    return controller.stream;
  }

  /// Avance de todos los días de un mes, leído desde SQLite.
  static Stream<List<DayProgress>> watchMonth(DateTime month) {
    final uid = FirebasePaths.uid;
    final from = FirebasePaths.dateKey(DateTime(month.year, month.month));
    final to = FirebasePaths.dateKey(DateTime(month.year, month.month + 1));
    final controller = StreamController<List<DayProgress>>();
    StreamSubscription<String>? localSub;
    var emitiendo = false;
    var pendiente = false;

    Future<void> emitir() async {
      if (emitiendo) {
        pendiente = true;
        return;
      }
      emitiendo = true;

      try {
        do {
          pendiente = false;
          final totales = await LocalDatabase.routineTotals(uid);
          final diasDescanso = await LocalDatabase.restDayNames(uid);
          final historial = await LocalDatabase.historyInRange(uid, from, to);
          final first = DateTime(month.year, month.month, 1);
          final lastDay = DateTime(month.year, month.month + 1, 0).day;
          final days = <DayProgress>[];

          for (var d = 1; d <= lastDay; d++) {
            final date = DateTime(first.year, first.month, d);
            final key = FirebasePaths.dateKey(date);
            final nombreDia = kDiasSemana[date.weekday - 1];
            final total = totales[nombreDia] ?? 0;
            final completed = historial[key]?.length ?? 0;
            days.add(
              DayProgress(
                date: key,
                completed: total > 0 && completed > total ? total : completed,
                total: total,
                isRestDay: diasDescanso.contains(nombreDia),
              ),
            );
          }

          if (!controller.isClosed) controller.add(days);
        } while (pendiente && !controller.isClosed);
      } catch (e) {
        if (!controller.isClosed) controller.addError(e);
      } finally {
        emitiendo = false;
      }
    }

    controller.onListen = () {
      unawaited(emitir());
      unawaited(HistoryService.pullMonth(month));
      localSub = LocalDatabase.changes.listen((tabla) {
        if (tabla == 'history' || tabla == 'routines') {
          unawaited(emitir());
        }
      });
    };
    controller.onCancel = () async {
      await localSub?.cancel();
    };

    return controller.stream;
  }
}
