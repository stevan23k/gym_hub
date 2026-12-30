import 'package:gym_hub/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_hub/ruta/app_transitions.dart';
import 'package:gym_hub/widgets/day_cards.dart';

void main() {
  testWidgets('container transform expands from source widget and pops back', (
    tester,
  ) async {
    late GoRouter router;

    router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          pageBuilder: (_, state) => appTransitionPage(
            state,
            Scaffold(
              body: Center(
                child: Builder(
                  builder: (cardContext) => SizedBox(
                    width: 240,
                    height: 80,
                    child: ElevatedButton(
                      onPressed: () => pushContainerTransform<void>(
                        cardContext,
                        '/detail',
                        borderRadius: BorderRadius.circular(40),
                        color: Colors.blue,
                      ),
                      child: const Text('Abrir detalle'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/detail',
          pageBuilder: (_, state) => appTransitionPage(
            state,
            Scaffold(
              appBar: AppBar(title: const Text('Detalle')),
              body: Column(
                children: [
                  const SizedBox(height: 300),
                  Center(
                    child: ElevatedButton(
                      onPressed: () => router.pop(),
                      child: const Text('Volver'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abrir detalle'));
    await tester.pump();
    // Mid-transition frame: verifies ClipRRect + FittedBox renders with no overflow.
    await tester.pump(const Duration(milliseconds: 180));
    expect(tester.takeException(), isNull);
    expect(find.byType(FittedBox), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Detalle'), findsOneWidget);
    expect(find.text('Volver'), findsOneWidget);

    await tester.tap(find.text('Volver'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(find.text('Abrir detalle'), findsOneWidget);
  });

  testWidgets('DayCard captures rest color and pill radius in onContainerTap', (
    tester,
  ) async {
    ContainerTransformOrigin? captured;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: DayCard(
              day: 'Domingo',
              isRestDay: true,
              onContainerTap: (origin) => captured = origin,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Domingo'));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.borderRadius, BorderRadius.circular(50));
    expect(captured!.borderWidth, 4);
    expect(captured!.rect.size, const Size(350, 95));
  });
}
