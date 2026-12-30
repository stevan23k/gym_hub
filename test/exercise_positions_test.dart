import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/exercise.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/widgets/exercise_preview.dart';

void main() {
  late Exercise paired;
  late Exercise single;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ExerciseService.load();
    paired = await ExerciseService.details(
      ExerciseService.all.firstWhere((e) => e.id == 'ab-wheel-rollout'),
    );
    single = await ExerciseService.details(
      ExerciseService.all.firstWhere((e) => e.id == 'pyramid-pose'),
    );
  });

  testWidgets('alterna las posiciones y oculta el selector en poses únicas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> show(Exercise exercise) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: ExercisePreviewSheet(exercise: exercise, allowSelect: false),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder visible(String asset) => find
        .byWidgetPredicate((w) => w is Image && w.image == AssetImage(asset))
        .hitTestable();
    await show(paired);
    expect(visible(paired.images.startAsset!), findsOneWidget);
    await tester.tap(find.text('Final'));
    await tester.pumpAndSettle();
    expect(visible(paired.images.peakAsset!), findsOneWidget);
    expect(visible(paired.images.startAsset!), findsNothing);
    await show(single);
    expect(find.text('Final'), findsNothing);
    expect(visible(single.images.mainAsset!), findsOneWidget);
  });
}
