import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/ruta/rutas.dart';

/// Pestañas principales de la app.
///
/// Agregar una pestaña nueva es tan simple como sumar un valor al enum y una
/// rama en [AppRouter]. El menú inferior y el título se generan desde acá.
enum AppTab {
  inicio(path: Rutas.inicio, icon: LucideIcons.house),
  calendario(path: Rutas.calendario, icon: LucideIcons.calendar),
  estadisticas(
    path: Rutas.estadisticas,
    icon: LucideIcons.chart_no_axes_column,
  ),
  configuracion(path: Rutas.configuracion, icon: LucideIcons.settings);

  const AppTab({required this.path, required this.icon});

  final String path;
  String label(AppLocalizations l) => switch (this) {
    inicio => l.tabInicio,
    calendario => l.tabCalendario,
    estadisticas => l.tabEstadisticas,
    configuracion => l.tabConfiguracion,
  };
  String title(AppLocalizations l) => this == inicio ? l.appName : label(l);
  final IconData icon;
}
