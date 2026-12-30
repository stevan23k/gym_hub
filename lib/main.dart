import 'package:gym_hub/services/reminders.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:gym_hub/firebase_options.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/ruta/app_router.dart';
import 'package:gym_hub/ruta/auth_refresh.dart';
import 'package:gym_hub/services/database_factory.dart';
import 'package:gym_hub/services/local_database.dart';
import 'package:gym_hub/themes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDatabaseFactory();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await LocalDatabase.init();
  await languageController.load();
  await themeController.load();
  Reminders.start();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AuthRefreshNotifier _auth = AuthRefreshNotifier();
  late final AppRouter _router = AppRouter(_auth);

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([themeController, languageController]),
      builder: (context, _) {
        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          locale: languageController.value,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateTitle: (context) => context.l10n.appName,
          theme: themeController.theme,
          routerConfig: _router.router,
        );
      },
    );
  }
}
