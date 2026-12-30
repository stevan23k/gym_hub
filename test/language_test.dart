import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/screens/settings.dart';
import 'package:gym_hub/widgets/nav_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('el selector cambia toda la interfaz y recuerda el idioma', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ValueListenableBuilder<Locale>(
        valueListenable: languageController,
        builder: (context, locale, _) => MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: const SafeArea(child: LanguageTile()),
            bottomNavigationBar: NavBar(currentIndex: 3, onTap: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final (label, choice, tab, code) in [
      ('Idioma', 'English', 'Settings', 'en'),
      ('Language', 'Deutsch', 'Einstellungen', 'de'),
      ('Sprache', 'Español', 'Configuración', 'es'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
      await tester.pumpAndSettle();
      expect(find.byTooltip(tab), findsOneWidget);
      expect(find.text(choice), findsOneWidget);
      final restored = LanguageController();
      await restored.load();
      expect(restored.value, Locale(code));
      expect(tester.takeException(), isNull);
    }
  });
  test('una preferencia desconocida vuelve al español', () async {
    SharedPreferences.setMockInitialValues({'app_language': 'xx'});
    final controller = LanguageController();
    await controller.load();
    expect(controller.value, const Locale('es'));
  });
}
