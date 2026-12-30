import 'package:gym_hub/services/reminders.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/ruta/app_tabs.dart';
import 'package:gym_hub/services/migration_service.dart';
import 'package:gym_hub/services/sync_service.dart';
import 'package:gym_hub/services/update_service.dart';
import 'package:gym_hub/widgets/nav_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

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
  static const _dismissedVersionKey = 'update_dismissed_version';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_inicializar());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_comprobarActualizacion());
    });
  }

  Future<void> _inicializar() async {
    await MigrationService.limpiarEjercicioDemo();
    await SyncService.pullAll();
  }

  Future<void> _comprobarActualizacion({bool manual = false}) async {
    final update = await UpdateService.checkForUpdate();
    if (!mounted) return;

    if (update == null) {
      if (manual) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.updateUpToDate)));
      }
      return;
    }

    if (!manual) {
      final prefs = await SharedPreferences.getInstance();
      final dismissed = prefs.getString(_dismissedVersionKey);
      if (dismissed == update.latestVersion) return;
    }

    if (!mounted) return;
    await _mostrarDialogoActualizacion(update);
  }

  Future<void> _mostrarDialogoActualizacion(UpdateInfo update) async {
    final scheme = Theme.of(context).colorScheme;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          title: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.system_update_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(context.l10n.updateAvailable, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  update.latestVersion,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l10n.updateNotes,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      update.notes.isEmpty
                          ? context.l10n.updateGenericNotes
                          : update.notes,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString(
                  _dismissedVersionKey,
                  update.latestVersion,
                );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: Text(context.l10n.updateLater),
            ),
            FilledButton.icon(
              onPressed: () async {
                final uri = Uri.parse(update.url);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(context.l10n.updateView),
            ),
          ],
        );
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(Reminders.refresh());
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
          tab.title(context.l10n),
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
