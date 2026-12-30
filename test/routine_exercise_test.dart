import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/models/day.dart';

void main() {
  test('reordenar conserva los identificadores y los datos al guardar y volver a abrir', () {
    final day = DayRoutine(
      name: 'Martes',
      exercises: [
        const RoutineExercise(
          id: 'a',
          name: 'Plancha',
          series: 2,
          reps: 0,
          durationSeconds: 45,
        ),
        const RoutineExercise(
          id: 'b',
          name: 'Plancha',
          series: 2,
          reps: 0,
          durationSeconds: 45,
        ),
        const RoutineExercise(id: 'c', name: 'Remo', series: 3, reps: 10),
      ],
    );
    final moved = day.moveExercise(0, 2, ['a', 'b', 'c']);
    final saved = DayRoutine.fromJson(moved.toJson());
    expect(saved.exercises.map((e) => e.storageId), ['b', 'c', 'a']);
    expect(saved.exercises.last.durationSeconds, 45);
    expect(saved.moveExercise(2, 0, ['b', 'c', 'a']).toJson(), day.toJson());
    expect(() => saved.moveExercise(0, 1, ['a', 'b', 'c']), throwsStateError);
  });

  group('RoutineExercise por tiempo', () {
    test('conserva los identificadores de los ejercicios antiguos', () {
      expect(RoutineExercise.idFrom('Sentadilla', 4, 10), 'sentadilla|4|10');

      final exercise = RoutineExercise.fromJson({
        'name': 'Sentadilla',
        'series': 4,
        'reps': 10,
      });

      expect(exercise.isTimed, isFalse);
      expect(exercise.storageId, 'sentadilla|4|10');
    });

    test('serializa y deserializa la duración', () {
      final exercise = RoutineExercise(
        name: 'Plancha',
        series: 3,
        reps: 0,
        durationSeconds: 45,
      );

      final json = exercise.toJson();
      expect(json['durationSeconds'], 45);
      expect(json['reps'], 0);

      final restored = RoutineExercise.fromJson(json);
      expect(restored.isTimed, isTrue);
      expect(restored.durationSeconds, 45);
      expect(restored.storageId, exercise.storageId);
    });

    test('la duración forma parte del identificador de historial', () {
      final corto = RoutineExercise.idFrom('Plancha', 3, 0, 30);
      final largo = RoutineExercise.idFrom('Plancha', 3, 0, 60);
      final reps = RoutineExercise.idFrom('Plancha', 3, 12);

      expect(corto, isNot(largo));
      expect(corto, isNot(reps));
      expect(corto, contains('30s'));
    });

    test('ignora duraciones vacías o inválidas', () {
      final exercise = RoutineExercise.fromJson({
        'name': 'Plancha',
        'series': 2,
        'reps': 0,
        'durationSeconds': 0,
      });

      expect(exercise.isTimed, isFalse);
      expect(exercise.durationSeconds, isNull);
      expect(exercise.toJson().containsKey('durationSeconds'), isFalse);
    });
  });
}
