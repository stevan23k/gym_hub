import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:gym_hub/firebase_options.dart';
import 'package:gym_hub/ruta/app_router.dart';
import 'package:gym_hub/ruta/auth_refresh.dart';
import 'package:gym_hub/services/database_factory.dart';
import 'package:gym_hub/services/local_database.dart';
import 'package:gym_hub/themes.dart';

import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDatabaseFactory();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await LocalDatabase.init();
  await initializeDateFormatting('es');
  await themeController.load();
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
    return ValueListenableBuilder<AppThemeOption>(
      valueListenable: themeController,
      builder: (context, _, _) {
        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'Gym Hub',
          theme: themeController.theme,
          routerConfig: _router.router,
        );
      },
    );
  }
}
