import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/models/day_progress.dart';
import 'package:gym_hub/widgets/day_cards.dart';

void main() {
  group('DayRoutine rest day model', () {
    test('defaults isRestDay to false when absent in JSON', () {
      final routine = DayRoutine.fromJson({
        'name': 'Lunes',
        'exercises': const [],
      });

      expect(routine.name, 'Lunes');
      expect(routine.isRestDay, isFalse);
    });

    test('serializes and deserializes isRestDay', () {
      final routine = DayRoutine(
        name: 'Domingo',
        isRestDay: true,
        exercises: const [
          RoutineExercise(name: 'Sentadilla', series: 4, reps: 10),
        ],
      );

      final json = routine.toJson();
      expect(json['isRestDay'], isTrue);

      final restored = DayRoutine.fromJson(json);
      expect(restored.isRestDay, isTrue);
      expect(restored.exercises, hasLength(1));
    });

    test('copyWith preserves isRestDay when updating exercises', () {
      final routine = DayRoutine(name: 'Martes', isRestDay: true);
      final updated = routine.copyWith(
        exercises: const [
          RoutineExercise(name: 'Press banca', series: 3, reps: 12),
        ],
      );

      expect(updated.isRestDay, isTrue);
      expect(updated.exercises, hasLength(1));
    });
  });

  group('DayCard rest day styling', () {
    AnimatedContainer findCardContainer(WidgetTester tester) {
      return tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer).first,
      );
    }

    testWidgets('uses the tertiary accent and rest label for rest day', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DayCard(
              day: 'Domingo',
              isRestDay: true,
              progress: DayProgress(
                date: '2026-12-06',
                completed: 0,
                total: 3,
                isRestDay: true,
              ),
            ),
          ),
        ),
      );

      final container = findCardContainer(tester);
      final decoration = container.decoration! as BoxDecoration;
      final scheme = Theme.of(tester.element(find.byType(DayCard))).colorScheme;
      expect(decoration.color, scheme.tertiary);
      expect(find.text('Domingo'), findsOneWidget);
      expect(find.text('Día de descanso'), findsOneWidget);
      expect(find.text('0%'), findsNothing);
    });

    testWidgets('keeps tertiary accent styling when today is a rest day', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DayCard(
              day: 'Jueves',
              variant: DayCardVariant.today,
              isRestDay: true,
            ),
          ),
        ),
      );

      final container = findCardContainer(tester);
      final decoration = container.decoration! as BoxDecoration;
      final scheme = Theme.of(tester.element(find.byType(DayCard))).colorScheme;
      expect(decoration.color, scheme.tertiaryContainer);
      expect(find.text('Hoy · Descanso'), findsOneWidget);
    });

    testWidgets('renders training day with progress ring when not rest day', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DayCard(
              day: 'Lunes',
              progress: DayProgress(date: '2026-11-30', completed: 2, total: 4),
            ),
          ),
        ),
      );

      final container = findCardContainer(tester);
      final decoration = container.decoration! as BoxDecoration;
      final scheme = Theme.of(tester.element(find.byType(DayCard))).colorScheme;
      expect(decoration.color, scheme.surface);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Día de descanso'), findsNothing);
    });
  });
}
