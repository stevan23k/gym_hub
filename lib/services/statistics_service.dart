import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/models/exercise_enums.dart';
import 'package:gym_hub/models/exercise_summary.dart';
import 'package:gym_hub/models/workout_stats.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/services/firebase_paths.dart';
import 'package:gym_hub/services/local_database.dart';

/// Calcula las estadísticas a partir del historial local.
///
/// El historial solo guarda identificadores de ejercicios. Para clasificarlos
/// por parte del cuerpo y músculos se usan las rutinas actuales (que conocen el
/// nombre de cada identificador) y el catálogo de ejercicios.
class StatisticsService {
  /// Lee todo el historial del usuario y arma el resumen de estadísticas.
  static Future<WorkoutStats> load({DateTime? now}) async {
    final uid = FirebasePaths.uid;
    final history = await LocalDatabase.allHistory(uid);
    final routines = await LocalDatabase.allRoutines(uid);
    final ids = <String>{
      for (final completados in history.values) ...completados,
    };
    final profiles = await _buildProfiles(ids, routines);
    return buildWorkoutStats(
      history: history,
      profilesById: profiles,
      now: now,
    );
  }

  static Future<Map<String, ExerciseProfile>> _buildProfiles(
    Set<String> ids,
    Map<String, DayRoutine> routines,
  ) async {
    if (ids.isEmpty) return const {};

    final routinesById = <String, RoutineExercise>{};
    for (final routine in routines.values) {
      for (final exercise in routine.exercises) {
        routinesById[exercise.storageId] = exercise;
      }
    }

    final namesById = <String, String>{};
    for (final id in ids) {
      final name = routinesById[id]?.name ?? _nameFromId(id);
      if (name != null && name.trim().isNotEmpty) {
        namesById[id] = name.trim();
      }
    }

    if (namesById.isEmpty) {
      return {
        for (final id in ids)
          id: const ExerciseProfile(name: 'Ejercicio personalizado'),
      };
    }

    try {
      await ExerciseService.load();
    } catch (e) {
      // Sin catálogo todavía se puede mostrar el historial, solo que sin
      // clasificación por parte del cuerpo ni músculos.
      debugPrint('No se pudo cargar el catálogo para estadísticas: $e');
      return {
        for (final id in ids)
          id: ExerciseProfile(name: namesById[id] ?? 'Ejercicio personalizado'),
      };
    }

    final cache = <String, ExerciseProfile?>{};
    final profiles = <String, ExerciseProfile>{};
    for (final id in ids) {
      final rawName = namesById[id] ?? 'Ejercicio personalizado';
      final normalized = normalizeExerciseText(rawName).trim();
      ExerciseProfile? profile;
      if (cache.containsKey(normalized)) {
        profile = cache[normalized];
      } else {
        profile = await _profileForName(rawName);
        cache[normalized] = profile;
      }
      profiles[id] = profile ?? ExerciseProfile(name: rawName);
    }
    return profiles;
  }

  static Future<ExerciseProfile?> _profileForName(String name) async {
    final summary = _findCatalog(name);
    if (summary == null) return null;

    try {
      final details = await ExerciseService.details(summary);
      return ExerciseProfile(
        name: summary.nameEs,
        bodyPart: details.bodyPart,
        primaryMuscles: details.primaryMuscles,
        secondaryMuscles: details.secondaryMuscles,
        imageAsset: summary.imageAsset,
      );
    } catch (_) {
      return ExerciseProfile(
        name: summary.nameEs,
        imageAsset: summary.imageAsset,
      );
    }
  }

  /// Busca por nombre en español o inglés, ignorando acentos y mayúsculas.
  static ExerciseSummary? _findCatalog(String name) {
    final direct = ExerciseService.findByName(name);
    if (direct != null) return direct;

    final normalized = normalizeExerciseText(name).trim();
    if (normalized.isEmpty) return null;
    for (final exercise in ExerciseService.all) {
      if (exercise.normalizedNameEs == normalized ||
          exercise.normalizedNameEn == normalized) {
        return exercise;
      }
    }
    return null;
  }

  /// Recupera el nombre de los identificadores del tipo `nombre|series|reps`.
  ///
  /// Los identificadores viejos que solo son números (marcas de tiempo) no
  /// tienen nombre y se resuelven únicamente con las rutinas actuales.
  static String? _nameFromId(String id) {
    final separador = id.indexOf('|');
    final candidato = (separador >= 0 ? id.substring(0, separador) : id).trim();
    if (candidato.isEmpty) return null;
    if (!RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ]').hasMatch(candidato)) return null;
    return candidato;
  }
}

/// Construye el resumen de estadísticas sin tocar base de datos ni catálogo.
///
/// [profilesById] debe tener una entrada por cada identificador que aparezca en
/// [history]. Es público para poder probar los cálculos de forma aislada.
WorkoutStats buildWorkoutStats({
  required Map<String, Set<String>> history,
  required Map<String, ExerciseProfile> profilesById,
  DateTime? now,
}) {
  final today = _dateOnly(now ?? DateTime.now());

  final activeDates = <DateTime>[];
  final activeKeys = <String>{};
  var totalCompleted = 0;
  var thisMonthCompleted = 0;
  var thisMonthActiveDays = 0;

  final bodyCompleted = <BodyPart, int>{};
  final bodyExercises = <BodyPart, Set<String>>{};
  final muscleScores = <Muscle, double>{};
  final muscleExercises = <Muscle, Set<String>>{};
  final exerciseCounts = <String, int>{};
  final exerciseProfiles = <String, ExerciseProfile>{};

  final weekdayActive = List<int>.filled(7, 0);
  final weekdayCompleted = List<int>.filled(7, 0);
  final heatCounts = <String, int>{};

  for (final entry in history.entries) {
    final date = _parseDate(entry.key);
    final completados = entry.value;
    if (date == null || completados.isEmpty) continue;

    final day = _dateOnly(date);
    final key = _dateKey(day);
    activeDates.add(day);
    activeKeys.add(key);
    totalCompleted += completados.length;
    heatCounts[key] = (heatCounts[key] ?? 0) + completados.length;

    weekdayActive[day.weekday - 1]++;
    weekdayCompleted[day.weekday - 1] += completados.length;

    if (day.year == today.year && day.month == today.month) {
      thisMonthActiveDays++;
      thisMonthCompleted += completados.length;
    }

    for (final id in completados) {
      final profile = profilesById[id];
      if (profile == null) continue;

      final exerciseKey = normalizeExerciseText(profile.name).trim();
      if (exerciseKey.isEmpty) continue;
      exerciseCounts[exerciseKey] = (exerciseCounts[exerciseKey] ?? 0) + 1;
      exerciseProfiles.putIfAbsent(exerciseKey, () => profile);

      final bodyPart = profile.bodyPart;
      if (bodyPart != null) {
        bodyCompleted[bodyPart] = (bodyCompleted[bodyPart] ?? 0) + 1;
        (bodyExercises[bodyPart] ??= <String>{}).add(exerciseKey);
      }

      for (final muscle in profile.primaryMuscles.toSet()) {
        muscleScores[muscle] = (muscleScores[muscle] ?? 0) + 1;
        (muscleExercises[muscle] ??= <String>{}).add(exerciseKey);
      }
      for (final muscle in profile.secondaryMuscles.toSet()) {
        if (profile.primaryMuscles.contains(muscle)) continue;
        muscleScores[muscle] = (muscleScores[muscle] ?? 0) + 0.5;
        (muscleExercises[muscle] ??= <String>{}).add(exerciseKey);
      }
    }
  }

  activeDates.sort();

  var bestStreak = 0;
  var run = 0;
  DateTime? previous;
  for (final day in activeDates) {
    if (previous != null && day.difference(previous).inDays == 1) {
      run++;
    } else {
      run = 1;
    }
    if (run > bestStreak) bestStreak = run;
    previous = day;
  }

  var currentStreak = 0;
  if (activeKeys.isNotEmpty) {
    var cursor = activeKeys.contains(_dateKey(today))
        ? today
        : today.subtract(const Duration(days: 1));
    while (activeKeys.contains(_dateKey(cursor))) {
      currentStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
  }

  final heatmap = _buildHeatmap(today, heatCounts);

  final firstDate = activeDates.isEmpty ? null : activeDates.first;
  final lastDate = activeDates.isEmpty ? null : activeDates.last;

  final recentStart = today.subtract(const Duration(days: 27));
  var recentActive = 0;
  for (final day in activeDates) {
    if (!day.isBefore(recentStart) && !day.isAfter(today)) recentActive++;
  }
  final span = firstDate == null
      ? 28
      : math.min(28, today.difference(firstDate).inDays + 1);
  final consistency = span <= 0
      ? 0.0
      : (recentActive / span).clamp(0.0, 1.0).toDouble();

  final averagePerSession = activeDates.isEmpty
      ? 0.0
      : totalCompleted / activeDates.length;

  final weekdays = [
    for (var i = 0; i < 7; i++)
      WeekdayStat(
        weekday: i + 1,
        activeDays: weekdayActive[i],
        completed: weekdayCompleted[i],
      ),
  ];

  final bodyParts =
      bodyCompleted.entries
          .map(
            (entry) => BodyPartStat(
              bodyPart: entry.key,
              completed: entry.value,
              exercises: bodyExercises[entry.key]?.length ?? 0,
            ),
          )
          .toList()
        ..sort((a, b) => b.completed.compareTo(a.completed));

  final muscles =
      muscleScores.entries
          .map(
            (entry) => MuscleStat(
              muscle: entry.key,
              score: entry.value,
              exercises: muscleExercises[entry.key]?.length ?? 0,
            ),
          )
          .toList()
        ..sort((a, b) {
          final byScore = b.score.compareTo(a.score);
          if (byScore != 0) return byScore;
          return a.muscle.label.compareTo(b.muscle.label);
        });

  final exercises =
      exerciseCounts.entries
          .map(
            (entry) => ExerciseStat(
              name: exerciseProfiles[entry.key]!.name,
              count: entry.value,
              bodyPart: exerciseProfiles[entry.key]!.bodyPart,
              imageAsset: exerciseProfiles[entry.key]!.imageAsset,
            ),
          )
          .toList()
        ..sort((a, b) {
          final byCount = b.count.compareTo(a.count);
          if (byCount != 0) return byCount;
          return a.name.compareTo(b.name);
        });

  return WorkoutStats(
    currentStreak: currentStreak,
    bestStreak: bestStreak,
    activeDays: activeDates.length,
    totalCompleted: totalCompleted,
    distinctExercises: exerciseCounts.length,
    averagePerSession: averagePerSession,
    consistency: consistency,
    thisMonthActiveDays: thisMonthActiveDays,
    thisMonthCompleted: thisMonthCompleted,
    heatmap: heatmap,
    weekdays: weekdays,
    bodyParts: bodyParts,
    muscles: muscles,
    exercises: exercises,
    firstDate: firstDate,
    lastDate: lastDate,
  );
}

List<HeatmapDay> _buildHeatmap(DateTime today, Map<String, int> heatCounts) {
  final monday = today.subtract(Duration(days: today.weekday - 1));
  final start = monday.subtract(const Duration(days: 11 * 7));

  final days = <HeatmapDay>[];
  for (var week = 0; week < 12; week++) {
    for (var weekday = 0; weekday < 7; weekday++) {
      final date = start.add(Duration(days: week * 7 + weekday));
      final esHoy = _sameDay(date, today);
      days.add(
        HeatmapDay(
          date: date,
          completed: heatCounts[_dateKey(date)] ?? 0,
          isFuture: date.isAfter(today),
          isToday: esHoy,
        ),
      );
    }
  }
  return days;
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime? _parseDate(String value) {
  final parsed = DateTime.tryParse(value);
  return parsed == null ? null : _dateOnly(parsed);
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
