import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/screens/add_exercise.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/themes.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ExerciseService.load();
  });

  testWidgets('permite pasar de repeticiones a tiempo al agregar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppThemes.light,
        home: const AddExerciseScreen(dayName: 'Lunes'),
      ),
    );

    await tester.pump();
    expect(find.text('Buscar ejercicio'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).first,
      'Ejercicio inventado de prueba',
    );
    await tester.pump();
    await tester.tap(find.textContaining('Usar «'));
    await tester.pumpAndSettle();

    expect(find.text('Tiempo'), findsOneWidget);
    await tester.tap(find.text('Tiempo'));
    await tester.pumpAndSettle();

    expect(find.text('Minutos'), findsOneWidget);
    expect(find.text('Segundos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
