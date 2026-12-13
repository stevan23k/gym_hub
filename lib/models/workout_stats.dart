import 'exercise_enums.dart';

/// Información de un ejercicio necesaria para clasificar las estadísticas.
///
/// El nombre es el que se muestra en la app; el resto de los campos se toman
/// del catálogo cuando el ejercicio existe en él.
class ExerciseProfile {
  const ExerciseProfile({
    required this.name,
    this.bodyPart,
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
    this.imageAsset,
  });

  final String name;
  final BodyPart? bodyPart;
  final List<Muscle> primaryMuscles;
  final List<Muscle> secondaryMuscles;
  final String? imageAsset;
}

/// Un día dentro del mapa de calor de las últimas semanas.
class HeatmapDay {
  const HeatmapDay({
    required this.date,
    required this.completed,
    required this.isFuture,
    required this.isToday,
  });

  final DateTime date;
  final int completed;
  final bool isFuture;
  final bool isToday;
}

/// Actividad acumulada de un día de la semana (1 = lunes, 7 = domingo).
class WeekdayStat {
  const WeekdayStat({
    required this.weekday,
    required this.activeDays,
    required this.completed,
  });

  final int weekday;
  final int activeDays;
  final int completed;
}

/// Veces que se completó un ejercicio de una parte del cuerpo.
class BodyPartStat {
  const BodyPartStat({
    required this.bodyPart,
    required this.completed,
    required this.exercises,
  });

  final BodyPart bodyPart;
  final int completed;
  final int exercises;
}

/// Puntaje de un músculo: 1 por cada aparición como primario y 0.5 como
/// secundario.
class MuscleStat {
  const MuscleStat({
    required this.muscle,
    required this.score,
    required this.exercises,
  });

  final Muscle muscle;
  final double score;
  final int exercises;
}

/// Ejercicio agrupado por nombre, con la cantidad de veces completado.
class ExerciseStat {
  const ExerciseStat({
    required this.name,
    required this.count,
    this.bodyPart,
    this.imageAsset,
  });

  final String name;
  final int count;
  final BodyPart? bodyPart;
  final String? imageAsset;
}

/// Resumen completo que consume la pantalla de estadísticas.
class WorkoutStats {
  const WorkoutStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.activeDays,
    required this.totalCompleted,
    required this.distinctExercises,
    required this.averagePerSession,
    required this.consistency,
    required this.thisMonthActiveDays,
    required this.thisMonthCompleted,
    required this.heatmap,
    required this.weekdays,
    required this.bodyParts,
    required this.muscles,
    required this.exercises,
    this.firstDate,
    this.lastDate,
  });

  final int currentStreak;
  final int bestStreak;
  final int activeDays;
  final int totalCompleted;
  final int distinctExercises;
  final double averagePerSession;

  /// Porcentaje (0 a 1) de los últimos 28 días con actividad.
  final double consistency;
  final int thisMonthActiveDays;
  final int thisMonthCompleted;

  /// Días en orden por semana (columnas) y día de la semana (filas).
  final List<HeatmapDay> heatmap;
  final List<WeekdayStat> weekdays;
  final List<BodyPartStat> bodyParts;
  final List<MuscleStat> muscles;
  final List<ExerciseStat> exercises;
  final DateTime? firstDate;
  final DateTime? lastDate;

  bool get hasData => totalCompleted > 0;

  /// Mayor cantidad de ejercicios completados en un día del mapa de calor.
  int get heatmapMax {
    var maximo = 0;
    for (final day in heatmap) {
      if (day.completed > maximo) maximo = day.completed;
    }
    return maximo;
  }

  WeekdayStat? get topWeekday {
    WeekdayStat? mejor;
    for (final day in weekdays) {
      if (day.activeDays == 0) continue;
      if (mejor == null || day.activeDays > mejor.activeDays) mejor = day;
    }
    return mejor;
  }

  BodyPartStat? get topBodyPart => bodyParts.isEmpty ? null : bodyParts.first;

  MuscleStat? get topMuscle => muscles.isEmpty ? null : muscles.first;

  /// Los ejercicios más repetidos, listos para mostrar.
  List<ExerciseStat> get topExercises =>
      exercises.length <= 5 ? exercises : exercises.sublist(0, 5);
}
