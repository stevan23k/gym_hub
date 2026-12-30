import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/models/exercise_enums.dart';
import 'package:gym_hub/models/exercise_filters.dart';
import 'package:gym_hub/screens/add_exercise.dart';
import 'package:gym_hub/screens/edit_exercise.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/widgets/exercise_filter_button.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ExerciseService.load();
  });

  test('combina grupos, alternativas, texto y músculos secundarios', () {
    final filters = ExerciseFilters()
      ..parts.add(BodyPart.chest)
      ..muscles.add(Muscle.tricepsBrachii)
      ..equipment.addAll([Equipment.barbell, Equipment.dumbbell])
      ..goals.add(ExerciseGoal.hypertrophy)
      ..categories.add(ExerciseCategory.strength)
      ..difficulty.add(Difficulty.intermediate);
    final press = ExerciseService.findByName('Press de Banca con Barra')!;
    final dumbbell = ExerciseService.findByName(
      'Press de Banca con Mancuernas',
    )!;
    expect(
      ExerciseService.search('press banca', filters: filters),
      containsAll([press, dumbbell]),
    );
    expect(
      ExerciseService.search('sentadilla', filters: filters),
      isNot(contains(press)),
    );
    filters.primaryOnly = true;
    expect(filters.matches(press), isFalse);
    filters.muscles
      ..clear()
      ..add(Muscle.pectoralisMajor);
    expect(filters.matches(press), isTrue);
    filters.difficulty.clear();
    filters.difficulty.add(Difficulty.beginner);
    expect(filters.matches(press), isFalse);
  });

  test('peso corporal sin texto y combinación sin resultados', () {
    final filters = ExerciseFilters()..equipment.add(null);
    final results = ExerciseService.search('', filters: filters);
    expect(results, isNotEmpty);
    expect(results.every((e) => e.equipment == null), isTrue);
    expect(
      ExerciseService.search('Press de Banca con Barra', filters: filters),
      isEmpty,
    );
  });

  Future<void> mount(
    WidgetTester tester,
    Widget screen, {
    String lang = 'es',
  }) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('aplica, cancela cambios y limpia sin borrar el texto', (
    tester,
  ) async {
    await mount(tester, const AddExerciseScreen(dayName: 'Lunes'));
    await tester.enterText(find.byType(TextField).first, 'press banca');
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Filtros'));
    await tap(tester, find.text('Equipo'));
    await tester.enterText(find.byType(TextField).last, 'mancuerna');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Mancuerna'));
    final count = ExerciseService.search('press banca')
        .where((e) => e.equipment == Equipment.dumbbell)
        .length;
    await tap(tester, find.text('Ver resultados ($count)'));
    ExerciseFilters current() => tester
        .widget<ExerciseFilterButton>(find.byType(ExerciseFilterButton))
        .filters;
    expect(current().equipment, contains(Equipment.dumbbell));
    await tap(tester, find.byTooltip('Filtros'));
    await tap(tester, find.text('Limpiar filtros'));
    await tap(tester, find.byType(CloseButton));
    expect(current().count, 1);
    await tap(tester, find.byTooltip('Filtros'));
    await tap(tester, find.text('Limpiar filtros'));
    await tap(tester, find.textContaining('Ver resultados'));
    expect(current().count, 0);
    expect(find.text('press banca'), findsOneWidget);
  });

  testWidgets('editar permite buscar un reemplazo sin sobrescribir el nombre', (
    tester,
  ) async {
    await mount(
      tester,
      const EditExerciseScreen(
        dayName: 'Martes',
        index: 0,
        exercise: RoutineExercise(name: 'Personal', series: 3, reps: 8),
      ),
      lang: 'de',
    );
    await tap(tester, find.byTooltip('Filter'));
    await tap(tester, find.text('Körperbereich'));
    await tap(tester, find.text('Brust'));
    final matches = ExerciseService.all.where(
      (e) => e.bodyPart == BodyPart.chest,
    );
    await tap(tester, find.text('Ergebnisse anzeigen (${matches.length})'));
    expect(find.text('Personal'), findsOneWidget);
    await tap(tester, find.text(matches.first.nameDe));
    expect(find.text('Personal'), findsNothing);
    expect(find.text(matches.first.nameDe), findsOneWidget);
  });
}
