import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/exercise_enums.dart';
import 'package:gym_hub/models/workout_stats.dart';
import 'package:gym_hub/screens/statistics.dart';
import 'package:gym_hub/themes.dart';
import 'package:intl/date_symbol_data_local.dart';

final _hoy = DateTime(2026, 12, 13);

WorkoutStats _statsDeEjemplo() {
  final inicioMapa = _hoy.subtract(const Duration(days: 83));
  final heatmap = <HeatmapDay>[
    for (var i = 0; i < 84; i++)
      HeatmapDay(
        date: inicioMapa.add(Duration(days: i)),
        completed: i % 3 == 0 ? (i % 5) + 1 : 0,
        isFuture: false,
        isToday: i == 83,
      ),
  ];

  return WorkoutStats(
    currentStreak: 5,
    bestStreak: 9,
    activeDays: 37,
    totalCompleted: 128,
    distinctExercises: 24,
    averagePerSession: 3.5,
    consistency: 0.64,
    thisMonthActiveDays: 8,
    thisMonthCompleted: 30,
    heatmap: heatmap,
    weekdays: const [
      WeekdayStat(weekday: 1, activeDays: 3, completed: 9),
      WeekdayStat(weekday: 2, activeDays: 5, completed: 14),
      WeekdayStat(weekday: 3, activeDays: 6, completed: 17),
      WeekdayStat(weekday: 4, activeDays: 4, completed: 11),
      WeekdayStat(weekday: 5, activeDays: 2, completed: 6),
      WeekdayStat(weekday: 6, activeDays: 1, completed: 3),
      WeekdayStat(weekday: 7, activeDays: 0, completed: 0),
    ],
    bodyParts: const [
      BodyPartStat(bodyPart: BodyPart.chest, completed: 40, exercises: 6),
      BodyPartStat(bodyPart: BodyPart.upperLegs, completed: 32, exercises: 5),
      BodyPartStat(bodyPart: BodyPart.back, completed: 20, exercises: 4),
      BodyPartStat(bodyPart: BodyPart.shoulders, completed: 12, exercises: 3),
      BodyPartStat(bodyPart: BodyPart.core, completed: 10, exercises: 3),
      BodyPartStat(bodyPart: BodyPart.upperArms, completed: 8, exercises: 2),
    ],
    muscles: const [
      MuscleStat(muscle: Muscle.pectoralisMajor, score: 30, exercises: 6),
      MuscleStat(muscle: Muscle.quadriceps, score: 24, exercises: 5),
      MuscleStat(muscle: Muscle.latissimusDorsi, score: 18, exercises: 4),
      MuscleStat(muscle: Muscle.tricepsBrachii, score: 14.5, exercises: 5),
      MuscleStat(muscle: Muscle.bicepsBrachii, score: 10, exercises: 3),
      MuscleStat(muscle: Muscle.gluteusMaximus, score: 8, exercises: 3),
      MuscleStat(muscle: Muscle.rectusAbdominis, score: 6, exercises: 2),
      MuscleStat(muscle: Muscle.hamstrings, score: 4, exercises: 2),
    ],
    exercises: const [
      ExerciseStat(
        name: 'Press de banca con barra',
        count: 18,
        bodyPart: BodyPart.chest,
      ),
      ExerciseStat(
        name: 'Sentadilla trasera con barra',
        count: 15,
        bodyPart: BodyPart.upperLegs,
      ),
      ExerciseStat(name: 'Dominadas', count: 12, bodyPart: BodyPart.back),
      ExerciseStat(
        name: 'Press militar de pie',
        count: 9,
        bodyPart: BodyPart.shoulders,
      ),
      ExerciseStat(
        name: 'Curl de bíceps con mancuernas',
        count: 7,
        bodyPart: BodyPart.upperArms,
      ),
    ],
    firstDate: DateTime(2025, 1, 5),
    lastDate: _hoy,
  );
}

Future<void> _montar(
  WidgetTester tester,
  double ancho,
  ThemeData tema, [
  String lang = 'es',
]) async {
  tester.view.physicalSize = Size(ancho, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: tema,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: StatisticsContent(stats: _statsDeEjemplo()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('es');
  });

  testWidgets('el contenido se adapta a una pantalla angosta', (tester) async {
    await _montar(tester, 320, AppThemes.light);

    expect(tester.takeException(), isNull);
    expect(find.text('Racha actual'), findsOneWidget);
    expect(find.text('Partes del cuerpo'), findsOneWidget);
    expect(find.text('Músculos más trabajados'), findsOneWidget);
    expect(find.text('Ejercicios más repetidos'), findsOneWidget);
    expect(find.text('Press de banca con barra'), findsOneWidget);
  });

  for (final lang in ['en', 'de']) {
    testWidgets('estadísticas y fechas ($lang) a 320 px', (tester) async {
      await _montar(tester, 320, AppThemes.light, lang);
      expect(tester.takeException(), isNull);
      expect(
        find.textContaining(lang == 'en' ? 'Wednesday' : 'Mittwoch'),
        findsOneWidget,
      );
      expect(
        find.textContaining(lang == 'en' ? 'January' : 'Januar'),
        findsOneWidget,
      );
    });
  }

  testWidgets('el contenido funciona con el tema oscuro', (tester) async {
    await _montar(tester, 390, AppThemes.dark);

    expect(tester.takeException(), isNull);
    expect(find.text('Por día de la semana'), findsOneWidget);
    expect(find.text('Tu día más activo: Miércoles'), findsOneWidget);
  });
}
