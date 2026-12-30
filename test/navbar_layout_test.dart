import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/themes.dart';
import 'package:gym_hub/widgets/nav_bar.dart';

void main() {
  testWidgets('el dock entra en una pantalla angosta y navega al tocar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var index = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppThemes.light,
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            bottomNavigationBar: NavBar(
              currentIndex: index,
              onTap: (value) => setState(() => index = value),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(NavBar), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Calendario'));
    await tester.pumpAndSettle();

    expect(index, 1);

    // La etiqueta de la pestaña activa queda desplegada.
    final align = tester.widget<AnimatedAlign>(
      find.descendant(
        of: find.byTooltip('Calendario'),
        matching: find.byType(AnimatedAlign),
      ),
    );
    expect(align.widthFactor, 1);
    expect(tester.takeException(), isNull);
  });
}
