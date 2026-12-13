import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:gym_hub/ruta/rutas.dart';

/// Pestañas principales de la app.
///
/// Agregar una pestaña nueva es tan simple como sumar un valor al enum y una
/// rama en [AppRouter]. El menú inferior y el título se generan desde acá.
enum AppTab {
  inicio(
    path: Rutas.inicio,
    label: 'Inicio',
    title: 'Gym Hub',
    icon: LucideIcons.house,
  ),
  calendario(
    path: Rutas.calendario,
    label: 'Calendario',
    title: 'Calendario',
    icon: LucideIcons.calendar,
  ),
  estadisticas(
    path: Rutas.estadisticas,
    label: 'Estadísticas',
    title: 'Estadísticas',
    icon: LucideIcons.chart_no_axes_column,
  ),
  configuracion(
    path: Rutas.configuracion,
    label: 'Configuración',
    title: 'Configuración',
    icon: LucideIcons.settings,
  );

  const AppTab({
    required this.path,
    required this.label,
    required this.title,
    required this.icon,
  });

  final String path;
  final String label;
  final String title;
  final IconData icon;
}
