import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gym_hub/constants.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/models/exercise_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';
import 'exercise_service.dart';
import 'firebase_paths.dart';
import 'local_database.dart';
import 'streak_service.dart';

Map<String, Object> reminderPlan(
  DateTime now,
  Map<String, DayRoutine> routines,
  Set<String> done,
  AppLocalizations l,
) {
  final plan = <String, Object>{};
  final rest = routines.keys.where((day) => routines[day]!.isRestDay).toSet();
  for (var i = 0; i < 21; i++) {
    final date = DateTime(now.year, now.month, now.day + i);
    final key = FirebasePaths.dateKey(date);
    final day = routines[kDiasSemana[date.weekday - 1]];
    if (day == null ||
        day.isRestDay ||
        day.exercises.isEmpty ||
        done.contains(key)) {
      continue;
    }
    final scores = <Muscle, int>{};
    for (final exercise in day.exercises) {
      final summary = ExerciseService.findByName(exercise.name);
      if (summary == null) continue;
      for (final muscle in summary.primaryMuscles) {
        scores[muscle] = (scores[muscle] ?? 0) + exercise.series;
      }
    }
    final focus = scores.isEmpty
        ? null
        : scores.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    final streak = StreakService.calcular(
      done,
      ahora: date,
      diasDescanso: rest,
    );
    plan[key] = {
      'title': streak > 0 ? l.reminderStreak : l.reminderTitle,
      'body': focus == null
          ? l.reminderStart(
              ExerciseService.displayName(
                day.exercises.first.name,
                l.localeName,
              ),
            )
          : l.reminderFocus(focus.labels.localized(l.localeName)),
    };
  }
  if (plan.isNotEmpty) plan['label'] = l.reminders;
  return plan;
}

class Reminders {
  static const _channel = MethodChannel('pulse/reminders');
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static final enabled = ValueNotifier(false);
  static int _revision = 0;
  static void start() {
    if (!supported) return;
    AuthService.authStateChanges().listen((user) {
      enabled.value = false;
      refresh();
    });
    languageController.addListener(refresh);
    LocalDatabase.changes.listen((_) => refresh());
  }

  static Future<bool> toggle(bool value) async {
    final uid = AuthService.usuario?.uid;
    if (uid == null) return false;
    if (value && await _channel.invokeMethod<bool>('request') != true) {
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    if (uid != AuthService.usuario?.uid) return false;
    await prefs.setBool('reminders.$uid', value);
    await refresh();
    return enabled.value == value;
  }

  static Future<void> refresh() async {
    if (!supported) return;
    final revision = ++_revision;
    try {
      final uid = AuthService.usuario?.uid;
      final prefs = await SharedPreferences.getInstance();
      final active =
          uid != null &&
          prefs.getBool('reminders.$uid') == true &&
          await _channel.invokeMethod<bool>('allowed') == true;
      if (revision != _revision) return;
      enabled.value = active;
      var plan = <String, Object>{};
      if (active) {
        await ExerciseService.load();
        final routines = await LocalDatabase.allRoutines(uid);
        final dates = await LocalDatabase.completedDates(uid);
        if (revision != _revision) return;
        plan = reminderPlan(
          DateTime.now(),
          routines,
          dates,
          lookupAppLocalizations(languageController.value),
        );
      }
      await _channel.invokeMethod<void>('plan', jsonEncode(plan));
    } catch (e) {
      if (revision == _revision) enabled.value = false;
      debugPrint('Error de recordatorios: $e');
    }
  }
}
