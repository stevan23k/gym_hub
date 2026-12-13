import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_hub/ruta/app_tabs.dart';
import 'package:gym_hub/services/migration_service.dart';
import 'package:gym_hub/services/sync_service.dart';
import 'package:gym_hub/widgets/navBar.dart';

/// Contenedor de las pestañas principales.
///
/// GoRouter conserva una pila de navegación independiente por pestaña y este
/// shell solo se encarga de la barra inferior y del título. Para sumar una
/// pestaña alcanza con agregarla en [AppTab] y en las ramas del router.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_inicializar());
  }

  Future<void> _inicializar() async {
    await MigrationService.limpiarEjercicioDemo();
    await SyncService.pullAll();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(SyncService.pullAll());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tab = AppTab.values[widget.navigationShell.currentIndex];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        title: Text(
          tab.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: widget.navigationShell,
      bottomNavigationBar: NavBar(
        currentIndex: widget.navigationShell.currentIndex,
        onTap: (index) => widget.navigationShell.goBranch(
          index,
          initialLocation: index == widget.navigationShell.currentIndex,
        ),
      ),
    );
  }
}
