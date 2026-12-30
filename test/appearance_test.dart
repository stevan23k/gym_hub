import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/screens/appearance.dart';
import 'package:gym_hub/themes.dart';

void main() {
  testWidgets('lista todos los temas sin desbordar en pantallas angostas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppThemes.light,
        home: const AppearanceScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final option in AppThemeOption.values) {
      await tester.scrollUntilVisible(
        find.text(
          option.label(tester.element(find.byType(AppearanceScreen)).l10n),
        ),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
          option.label(tester.element(find.byType(AppearanceScreen)).l10n),
        ),
        findsOneWidget,
      );
    }
  });
}
