import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/services/reminders.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final monday = DateTime(2026, 12, 28);
  const custom = RoutineExercise(name: 'Mi ejercicio', series: 2, reps: 8);
  final days = {
    'Lunes': DayRoutine(name: '', exercises: [custom]),
    'Martes': DayRoutine(name: '', isRestDay: true, exercises: [custom]),
    'Miércoles': DayRoutine(name: ''),
  };
  final l = lookupAppLocalizations(languageController.value);

  test(
    'Omite días completos, vacíos y descansos incluso al cambiar de año',
    () {
      final plan = reminderPlan(monday, days, {'2026-12-28'}, l);
      expect(plan.keys, unorderedEquals(['label', '2027-01-04', '2027-01-11']));
    },
  );

  test('Solo anuncia la racha mientras sigue vigente', () {
    final plan = reminderPlan(monday, days, {'2026-12-27'}, l);
    expect(plan['2026-12-28'], {
      'title': l.reminderStreak,
      'body': l.reminderStart(custom.name),
    });
    expect((plan['2027-01-04'] as Map)['title'], l.reminderTitle);
  });

  test('Usa el músculo principal del catálogo', () async {
    await ExerciseService.load();
    final plan = reminderPlan(
      monday,
      {
        'Lunes': DayRoutine(
          name: '',
          exercises: [
            const RoutineExercise(name: 'Rueda Abdominal', series: 3, reps: 8),
          ],
        ),
      },
      {},
      l,
    );
    expect((plan['2026-12-28'] as Map)['body'], contains('Hoy trabajas'));
  });
}
