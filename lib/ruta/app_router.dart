import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/ruta/app_tabs.dart';
import 'package:gym_hub/ruta/app_transitions.dart';
import 'package:gym_hub/ruta/auth_refresh.dart';
import 'package:gym_hub/ruta/main_shell.dart';
import 'package:gym_hub/ruta/rutas.dart';
import 'package:gym_hub/ruta/splash_screen.dart';
import 'package:gym_hub/screens/add_exercise.dart';
import 'package:gym_hub/screens/appearance.dart';
import 'package:gym_hub/screens/calendar.dart';
import 'package:gym_hub/screens/edit_exercise.dart';
import 'package:gym_hub/screens/info_day.dart';
import 'package:gym_hub/screens/login.dart';
import 'package:gym_hub/screens/register.dart';
import 'package:gym_hub/screens/settings.dart';
import 'package:gym_hub/screens/statistics.dart';
import 'package:gym_hub/widgets/home/body.dart';

/// Router central de la app.
///
/// Estructura:
/// - `/` splash mientras Firebase restaura la sesión.
/// - `/login` y `/register` fuera del shell.
/// - `/home`, `/calendar`, `/stats` y `/settings` dentro de un
///   [StatefulShellRoute], cada una con su propia pila de navegación.
/// - Rutas hijas como `/home/day/:dayName` se abren en el navegador raíz
///   para mostrarse a pantalla completa sobre la barra inferior.
class AppRouter {
  AppRouter(this._auth);

  final AuthRefreshNotifier _auth;
  final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'root',
  );

  late final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: Rutas.splash,
    refreshListenable: _auth,
    redirect: _redirect,
    routes: [
      GoRoute(
        path: Rutas.splash,
        pageBuilder: (_, state) =>
            appTransitionPage(state, const SplashScreen()),
      ),
      GoRoute(
        path: Rutas.login,
        pageBuilder: (_, state) =>
            appTransitionPage(state, const LoginScreen()),
      ),
      GoRoute(
        path: Rutas.registro,
        pageBuilder: (_, state) =>
            appTransitionPage(state, const RegisterScreen()),
      ),
      StatefulShellRoute(
        pageBuilder: (_, state, navigationShell) => appTransitionPage(
          state,
          MainShell(navigationShell: navigationShell),
        ),
        navigatorContainerBuilder: (_, navigationShell, children) =>
            AnimatedBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        branches: [
          StatefulShellBranch(
            navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'inicio'),
            routes: [
              GoRoute(
                path: AppTab.inicio.path,
                builder: (_, _) => const Body(),
                routes: [
                  GoRoute(
                    path: 'day/:dayName',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (_, state) => appTransitionPage(
                      state,
                      InfoDayScreen(
                        dayName: state.pathParameters['dayName']!,
                        initialIsRestDay: state.extra == true,
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'add',
                        parentNavigatorKey: _rootNavigatorKey,
                        pageBuilder: (_, state) => appTransitionPage(
                          state,
                          AddExerciseScreen(
                            dayName: state.pathParameters['dayName']!,
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'edit/:index',
                        parentNavigatorKey: _rootNavigatorKey,
                        pageBuilder: (_, state) {
                          final index = int.tryParse(
                            state.pathParameters['index'] ?? '',
                          );
                          final exercise = state.extra;
                          if (index == null || exercise is! RoutineExercise) {
                            return appTransitionPage(
                              state,
                              const _RutaInvalidaScreen(),
                            );
                          }
                          return appTransitionPage(
                            state,
                            EditExerciseScreen(
                              dayName: state.pathParameters['dayName']!,
                              index: index,
                              exercise: exercise,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'calendario'),
            routes: [
              GoRoute(
                path: AppTab.calendario.path,
                builder: (_, _) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'estadisticas'),
            routes: [
              GoRoute(
                path: AppTab.estadisticas.path,
                builder: (_, _) => const StatisticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: GlobalKey<NavigatorState>(
              debugLabel: 'configuracion',
            ),
            routes: [
              GoRoute(
                path: AppTab.configuracion.path,
                builder: (_, _) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'appearance',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (_, state) =>
                        appTransitionPage(state, const AppearanceScreen()),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (_, state) => _RutaInvalidaScreen(uri: state.uri.toString()),
  );

  String? _redirect(BuildContext context, GoRouterState state) {
    final legacy = _legacyLocation(state.uri.path);
    if (legacy != null) return legacy;

    final enAuth =
        state.matchedLocation == Rutas.login ||
        state.matchedLocation == Rutas.registro;
    final enSplash = state.matchedLocation == Rutas.splash;

    if (!_auth.inicializado) {
      return enSplash ? null : Rutas.splash;
    }

    if (_auth.usuario == null) {
      return enAuth ? null : Rutas.login;
    }

    if (enAuth || enSplash) return Rutas.inicio;

    return null;
  }

  /// Rutas viejas en español que pueden quedar guardadas o abiertas desde
  /// enlaces. Se redirigen a sus equivalentes en inglés para no caer en la
  /// pantalla de error.
  String? _legacyLocation(String path) {
    switch (path) {
      case '/inicio':
        return Rutas.inicio;
      case '/calendario':
        return Rutas.calendario;
      case '/estadisticas':
        return Rutas.estadisticas;
      case '/configuracion':
      case '/config':
        return Rutas.configuracion;
      case '/configuracion/apariencia':
      case '/configuracion/aspecto':
      case '/configuracion/appearance':
      case '/settings/apariencia':
      case '/settings/aspecto':
      case '/config/themes':
      case '/config/aspect':
      case '/config/appearance':
      case '/config/apariencia':
        return Rutas.apariencia;
    }

    const prefijoInicio = '/inicio/';
    if (path.startsWith(prefijoInicio)) {
      return path
          .replaceFirst(prefijoInicio, '${Rutas.inicio}/')
          .replaceFirst('/dia/', '/day/')
          .replaceFirst('/agregar', '/add')
          .replaceFirst('/editar/', '/edit/');
    }

    return null;
  }
}

class _RutaInvalidaScreen extends StatelessWidget {
  const _RutaInvalidaScreen({this.uri});

  final String? uri;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(context.l10n.routeUnavailable),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.link_off, size: 54, color: scheme.secondary),
              const SizedBox(height: 16),
              Text(
                context.l10n.routeUnavailableBody,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
              if (uri != null) ...[
                const SizedBox(height: 8),
                Text(
                  uri!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go(Rutas.inicio),
                child: Text(context.l10n.routeBackHome),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
