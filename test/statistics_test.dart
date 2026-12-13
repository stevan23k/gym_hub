import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/models/exercise_enums.dart';
import 'package:gym_hub/models/workout_stats.dart';
import 'package:gym_hub/services/statistics_service.dart';

/// Domingo 13 de diciembre de 2026, el mismo día usado en la app.
final _ahora = DateTime(2026, 12, 13);

ExerciseProfile _perfil(
  String nombre, {
  BodyPart? parte,
  List<Muscle> primarios = const [],
  List<Muscle> secundarios = const [],
}) {
  return ExerciseProfile(
    name: nombre,
    bodyPart: parte,
    primaryMuscles: primarios,
    secondaryMuscles: secundarios,
  );
}

void main() {
  group('buildWorkoutStats', () {
    test('sin historial devuelve un resumen vacío con el mapa de calor', () {
      final stats = buildWorkoutStats(
        history: const {},
        profilesById: const {},
        now: _ahora,
      );

      expect(stats.hasData, isFalse);
      expect(stats.activeDays, 0);
      expect(stats.totalCompleted, 0);
      expect(stats.currentStreak, 0);
      expect(stats.bestStreak, 0);
      expect(stats.bodyParts, isEmpty);
      expect(stats.muscles, isEmpty);
      expect(stats.exercises, isEmpty);
      expect(stats.heatmap, hasLength(84));
      expect(stats.heatmap.last.isToday, isTrue);
      expect(stats.heatmap.last.date, DateTime(2026, 12, 13));
      expect(stats.heatmap.first.date, DateTime(2026, 9, 21));
    });

    test('calcula rachas, totales y promedios', () {
      final stats = buildWorkoutStats(
        history: {
          '2026-11-30': {'a'},
          '2026-12-01': {'a'},
          '2026-12-11': {'a'},
          '2026-12-12': {'a', 'b'},
          '2026-12-13': {'a'},
        },
        profilesById: {
          'a': _perfil(
            'Press de banca',
            parte: BodyPart.chest,
            primarios: [Muscle.pectoralisMajor],
            secundarios: [Muscle.tricepsBrachii],
          ),
          'b': _perfil(
            'Sentadilla',
            parte: BodyPart.upperLegs,
            primarios: [Muscle.quadriceps],
            secundarios: [Muscle.gluteusMaximus],
          ),
        },
        now: _ahora,
      );

      expect(stats.hasData, isTrue);
      expect(stats.activeDays, 5);
      expect(stats.totalCompleted, 6);
      expect(stats.distinctExercises, 2);
      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);
      expect(stats.averagePerSession, closeTo(1.2, 0.001));
      expect(stats.thisMonthActiveDays, 4);
      expect(stats.thisMonthCompleted, 5);
      expect(stats.firstDate, DateTime(2026, 11, 30));
      expect(stats.lastDate, DateTime(2026, 12, 13));
    });

    test('mapa de calor marca los días entrenados y los futuros', () {
      final stats = buildWorkoutStats(
        history: {
          '2026-12-07': {'a'},
          '2026-12-13': {'a', 'b'},
        },
        profilesById: {
          'a': _perfil('Press de banca', parte: BodyPart.chest),
          'b': _perfil('Sentadilla', parte: BodyPart.upperLegs),
        },
        now: _ahora,
      );

      final lunes = stats.heatmap.firstWhere(
        (dia) => dia.date == DateTime(2026, 12, 7),
      );
      final hoy = stats.heatmap.firstWhere((dia) => dia.isToday);

      expect(lunes.completed, 1);
      expect(hoy.completed, 2);
      expect(stats.heatmapMax, 2);
      expect(stats.heatmap.where((dia) => dia.isFuture), isEmpty);
    });

    test('agrupa por nombre los identificadores con distinta serie', () {
      final stats = buildWorkoutStats(
        history: {
          '2026-12-12': {'press de banca|4|10'},
          '2026-12-13': {'press de banca|3|12'},
        },
        profilesById: {
          'press de banca|4|10': _perfil(
            'Press de banca',
            parte: BodyPart.chest,
          ),
          'press de banca|3|12': _perfil(
            'Press de banca',
            parte: BodyPart.chest,
          ),
        },
        now: _ahora,
      );

      expect(stats.distinctExercises, 1);
      expect(stats.exercises, hasLength(1));
      expect(stats.exercises.first.name, 'Press de banca');
      expect(stats.exercises.first.count, 2);
      expect(stats.bodyParts.single.completed, 2);
      expect(stats.bodyParts.single.exercises, 1);
    });

    test('un músculo primario no suma de nuevo como secundario', () {
      final stats = buildWorkoutStats(
        history: {
          '2026-12-13': {'a'},
        },
        profilesById: {
          'a': _perfil(
            'Fondos',
            parte: BodyPart.chest,
            primarios: [Muscle.tricepsBrachii],
            secundarios: [Muscle.tricepsBrachii, Muscle.pectoralisMajor],
          ),
        },
        now: _ahora,
      );

      final triceps = stats.muscles.firstWhere(
        (m) => m.muscle == Muscle.tricepsBrachii,
      );
      final pectoral = stats.muscles.firstWhere(
        (m) => m.muscle == Muscle.pectoralisMajor,
      );

      expect(triceps.score, 1);
      expect(pectoral.score, 0.5);
      expect(stats.topMuscle?.muscle, Muscle.tricepsBrachii);
    });

    test('agrega actividad y ejercicios por día de la semana', () {
      final stats = buildWorkoutStats(
        history: {
          '2026-12-11': {'a'}, // viernes
          '2026-12-12': {'a', 'b'}, // sábado
          '2026-12-13': {'a'}, // domingo
        },
        profilesById: {
          'a': _perfil('Press de banca', parte: BodyPart.chest),
          'b': _perfil('Sentadilla', parte: BodyPart.upperLegs),
        },
        now: _ahora,
      );

      expect(stats.weekdays, hasLength(7));
      expect(stats.weekdays[0].activeDays, 0);
      expect(stats.weekdays[4].activeDays, 1); // viernes
      expect(stats.weekdays[4].completed, 1);
      expect(stats.weekdays[5].activeDays, 1); // sábado
      expect(stats.weekdays[5].completed, 2);
      expect(stats.weekdays[6].activeDays, 1); // domingo
      expect(stats.weekdays[6].completed, 1);
    });

    test('calcula la constancia sobre los últimos 28 días', () {
      final stats = buildWorkoutStats(
        history: {
          '2026-12-01': {'a'},
          '2026-12-08': {'a'},
          '2026-12-13': {'a'},
        },
        profilesById: {'a': _perfil('Press de banca', parte: BodyPart.chest)},
        now: _ahora,
      );

      // 3 días activos desde el 1 de diciembre (13 días de ventana).
      expect(stats.consistency, closeTo(3 / 13, 0.0001));
    });

    test('ordena partes, músculos y ejercicios de mayor a menor', () {
      final stats = buildWorkoutStats(
        history: {
          '2026-12-10': {'a', 'b'},
          '2026-12-11': {'b'},
          '2026-12-12': {'b'},
        },
        profilesById: {
          'a': _perfil(
            'Press de banca',
            parte: BodyPart.chest,
            primarios: [Muscle.pectoralisMajor],
            secundarios: [Muscle.tricepsBrachii],
          ),
          'b': _perfil(
            'Sentadilla',
            parte: BodyPart.upperLegs,
            primarios: [Muscle.quadriceps],
            secundarios: [Muscle.gluteusMaximus],
          ),
        },
        now: _ahora,
      );

      expect(stats.bodyParts.first.bodyPart, BodyPart.upperLegs);
      expect(stats.bodyParts.first.completed, 3);
      expect(stats.bodyParts.last.bodyPart, BodyPart.chest);
      expect(stats.muscles.first.muscle, Muscle.quadriceps);
      expect(stats.muscles.first.score, 3);
      expect(stats.exercises.first.name, 'Sentadilla');
      expect(stats.exercises.first.count, 3);
      expect(stats.topExercises.first.name, 'Sentadilla');
    });
  });
}
