import 'package:flutter/widgets.dart';
import 'package:gym_hub/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'generated/app_localizations.dart';
export 'generated/app_localizations.dart';

final languageController = LanguageController();

class LanguageController extends ValueNotifier<Locale> {
  LanguageController() : super(const Locale('es'));

  static const _key = 'app_language';
  static const names = {'es': 'Español', 'en': 'English', 'de': 'Deutsch'};

  Future<void> load() async {
    final code = (await SharedPreferences.getInstance()).getString(_key);
    value = Locale(names.containsKey(code) ? code! : 'es');
  }

  Future<void> select(String code) async {
    if (!names.containsKey(code) || code == value.languageCode) return;
    value = Locale(code);
    await (await SharedPreferences.getInstance()).setString(_key, code);
  }
}

extension LocalizedContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

extension Weekdays on AppLocalizations {
  String day(String key) => switch (kDiasSemana.indexOf(key)) {
    0 => dayLunes,
    1 => dayMartes,
    2 => dayMiercoles,
    3 => dayJueves,
    4 => dayViernes,
    5 => daySabado,
    6 => dayDomingo,
    _ => key,
  };
  String daysWord(int count) => count == 1 ? daySingular : dayPlural;
}
