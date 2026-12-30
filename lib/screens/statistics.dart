import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_hub/constants.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/exercise_enums.dart';
import 'package:gym_hub/models/workout_stats.dart';
import 'package:gym_hub/ruta/rutas.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/services/local_database.dart';
import 'package:gym_hub/services/statistics_service.dart';
import 'package:gym_hub/services/sync_service.dart';
import 'package:gym_hub/widgets/exercise_preview.dart';
import 'package:intl/intl.dart';

/// Pantalla de estadísticas del entrenamiento.
///
/// Lee todo el historial local y lo resume en rachas, totales, mapa de calor,
/// actividad por día de la semana, partes del cuerpo, músculos y ejercicios
/// más repetidos. Se refresca sola cuando cambia el historial o las rutinas.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen>
    with SingleTickerProviderStateMixin {
  /// Espera antes de recalcular para agrupar los muchos cambios que emite la
  /// sincronización cuando descarga varias filas seguidas.
  static const Duration _recargaDebounce = Duration(milliseconds: 380);

  WorkoutStats? _stats;
  Object? _error;
  bool _loading = true;
  int _generacion = 0;
  StreamSubscription<String>? _cambios;
  Timer? _recargaPendiente;

  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _entrada,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _slide =
      Tween<Offset>(begin: const Offset(0, 0.035), end: Offset.zero).animate(
        CurvedAnimation(parent: _entrada, curve: const Cubic(0.22, 1, 0.36, 1)),
      );

  @override
  void initState() {
    super.initState();
    _cambios = LocalDatabase.changes
        .where((tabla) => tabla == 'history' || tabla == 'routines')
        .listen((_) => _programarRecarga());
    unawaited(SyncService.pullAll());
    unawaited(_cargar());
  }

  void _programarRecarga() {
    _recargaPendiente?.cancel();
    _recargaPendiente = Timer(
      _recargaDebounce,
      () => unawaited(_cargar(silencioso: true)),
    );
  }

  @override
  void dispose() {
    _recargaPendiente?.cancel();
    _cambios?.cancel();
    _entrada.dispose();
    super.dispose();
  }

  Future<void> _cargar({bool silencioso = false}) async {
    _recargaPendiente?.cancel();
    _recargaPendiente = null;
    final generacion = ++_generacion;
    if (!silencioso && _stats == null) {
      setState(() => _loading = true);
    }

    try {
      final stats = await StatisticsService.load();
      if (!mounted || generacion != _generacion) return;
      final primeraVez = _stats == null;
      setState(() {
        _stats = stats;
        _loading = false;
        _error = null;
      });
      if (primeraVez) {
        if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
          _entrada.value = 1;
        } else {
          _entrada.forward(from: 0);
        }
      }
    } catch (e) {
      if (!mounted || generacion != _generacion) return;
      if (_stats == null) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_loading && _stats == null) {
      return Center(child: CircularProgressIndicator(color: scheme.primary));
    }

    if (_error != null && _stats == null) {
      return _StatusView(
        icon: LucideIcons.database,
        title: context.l10n.statsReadErrorTitle,
        message: context.l10n.statsReadErrorMessage,
        actionLabel: context.l10n.statsRetry,
        actionIcon: LucideIcons.refresh_cw,
        onAction: () => _cargar(),
      );
    }

    final stats = _stats;
    if (stats == null) {
      return Center(child: CircularProgressIndicator(color: scheme.primary));
    }

    if (!stats.hasData) {
      return _StatusView(
        icon: LucideIcons.chart_no_axes_column,
        title: context.l10n.statsEmptyTitle,
        message: context.l10n.statsEmptyMessage,
        actionLabel: context.l10n.statsGoTrain,
        actionIcon: LucideIcons.dumbbell,
        onAction: () => context.go(Rutas.inicio),
      );
    }

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return RefreshIndicator(
      color: scheme.primary,
      onRefresh: () => _cargar(silencioso: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, kDockClearance),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FadeTransition(
              opacity: reduceMotion ? kAlwaysCompleteAnimation : _fade,
              child: SlideTransition(
                position: reduceMotion
                    ? const AlwaysStoppedAnimation<Offset>(Offset.zero)
                    : _slide,
                child: StatisticsContent(stats: stats),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Contenido visual de la pantalla, separado para poder probarlo sin Firebase.
class StatisticsContent extends StatelessWidget {
  const StatisticsContent({super.key, required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HeroCard(stats: stats),
        const SizedBox(height: 16),
        _MetricGrid(stats: stats),
        const SizedBox(height: 16),
        _HeatmapCard(stats: stats),
        const SizedBox(height: 16),
        _WeekdayCard(stats: stats),
        const SizedBox(height: 16),
        _BodyPartCard(stats: stats),
        const SizedBox(height: 16),
        _MuscleCard(stats: stats),
        const SizedBox(height: 16),
        _ExerciseCard(stats: stats),
        const SizedBox(height: 18),
        _FooterNote(stats: stats),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Bloques de la pantalla
// ---------------------------------------------------------------------------

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onPrimary = scheme.onPrimary;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.secondary],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.28),
            blurRadius: 26,
            spreadRadius: -8,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -32,
              child: Icon(
                LucideIcons.flame,
                size: 156,
                color: onPrimary.withValues(alpha: 0.10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: onPrimary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: onPrimary.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Icon(
                          LucideIcons.flame,
                          size: 20,
                          color: onPrimary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.l10n.statsCurrentStreak,
                          style: TextStyle(
                            color: onPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${stats.currentStreak}',
                        style: TextStyle(
                          color: onPrimary,
                          fontSize: 54,
                          fontWeight: FontWeight.w800,
                          height: 0.95,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          context.l10n.daysWord(stats.currentStreak),
                          style: TextStyle(
                            color: onPrimary.withValues(alpha: 0.9),
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _mensajeRacha(context, stats),
                    style: TextStyle(
                      color: onPrimary.withValues(alpha: 0.9),
                      fontSize: 13.5,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HeroPill(
                        icon: LucideIcons.trophy,
                        label: context.l10n.statsBestStreak,
                        value: context.l10n.statsBestStreakValue(
                          stats.bestStreak.toString(),
                          context.l10n.daysWord(stats.bestStreak),
                        ),
                      ),
                      _HeroPill(
                        icon: LucideIcons.calendar_check,
                        label: context.l10n.statsActiveDays,
                        value: '${stats.activeDays}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _mensajeRacha(BuildContext context, WorkoutStats stats) {
    if (stats.currentStreak == 0) {
      return stats.bestStreak > 0
          ? context.l10n.statsStreakBestPast(
              stats.bestStreak.toString(),
              context.l10n.daysWord(stats.bestStreak),
            )
          : context.l10n.statsStreakStart;
    }
    if (stats.currentStreak == stats.bestStreak) {
      return context.l10n.statsStreakBestNow;
    }
    if (stats.currentStreak >= 3) {
      return context.l10n.statsStreakGood(stats.currentStreak.toString());
    }
    return context.l10n.statsStreakStarted;
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onPrimary = scheme.onPrimary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: onPrimary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: onPrimary.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: onPrimary),
          const SizedBox(width: 7),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: onPrimary.withValues(alpha: 0.82),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: onPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final metricas = [
      _Metrica(
        icon: LucideIcons.calendar_check,
        value: '${stats.activeDays}',
        label: context.l10n.statsMetricDaysTrained,
        accent: scheme.primary,
      ),
      _Metrica(
        icon: LucideIcons.dumbbell,
        value: '${stats.totalCompleted}',
        label: context.l10n.statsMetricExercisesCompleted,
        accent: scheme.secondary,
      ),
      _Metrica(
        icon: LucideIcons.list_checks,
        value: '${stats.distinctExercises}',
        label: context.l10n.statsMetricDistinctExercises,
        accent: scheme.tertiary,
      ),
      _Metrica(
        icon: LucideIcons.trending_up,
        value: stats.averagePerSession.toStringAsFixed(1),
        label: context.l10n.statsMetricPerSession,
        accent: scheme.primary,
      ),
      _Metrica(
        icon: LucideIcons.target,
        value: '${(stats.consistency * 100).round()}%',
        label: context.l10n.statsMetricConsistency,
        accent: scheme.secondary,
      ),
      _Metrica(
        icon: LucideIcons.calendar_days,
        value: '${stats.thisMonthActiveDays}',
        label: context.l10n.statsMetricSessionsMonth,
        accent: scheme.tertiary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columnas = constraints.maxWidth >= 560 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columnas,
            mainAxisExtent: 84,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: metricas.length,
          itemBuilder: (context, index) =>
              _MetricTile(metrica: metricas[index]),
        );
      },
    );
  }
}

class _Metrica {
  const _Metrica({
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accent;
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.metrica});

  final _Metrica metrica;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: metrica.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(metrica.icon, size: 18, color: metrica.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metrica.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  metrica.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: scheme.onSurfaceVariant,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeatmapCard extends StatelessWidget {
  const _HeatmapCard({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return _SectionCard(
      icon: LucideIcons.activity,
      title: context.l10n.statsHeatmapTitle,
      subtitle: context.l10n.statsHeatmapSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heatmap(stats: stats),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                context.l10n.statsLess,
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(width: 6),
              for (var i = 0; i < 4; i++) ...[
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(
                      alpha: i == 0 ? 0.16 : 0.28 + i * 0.2,
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                if (i < 3) const SizedBox(width: 3),
              ],
              const SizedBox(width: 6),
              Text(
                context.l10n.statsMore,
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maximo = stats.heatmapMax;

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 3.0;
        const labelWidth = 16.0;
        final disponible = constraints.maxWidth - labelWidth - 6;
        final celda = ((disponible - gap * 11) / 12).clamp(10.0, 22.0);
        final ancho = celda * 12 + gap * 11;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: labelWidth + 6,
              child: Column(
                children: [
                  for (var i = 0; i < 7; i++) ...[
                    if (i > 0) const SizedBox(height: gap),
                    SizedBox(
                      height: celda,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          context.l10n.weekdayInitials.split(',')[i % 7],
                          style: TextStyle(
                            fontSize: 9,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              width: ancho,
              child: Row(
                children: [
                  for (var semana = 0; semana < 12; semana++) ...[
                    if (semana > 0) const SizedBox(width: gap),
                    Column(
                      children: [
                        for (var dia = 0; dia < 7; dia++) ...[
                          if (dia > 0) const SizedBox(height: gap),
                          _HeatCell(
                            day: stats.heatmap[semana * 7 + dia],
                            maximo: maximo,
                            size: celda,
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({
    required this.day,
    required this.maximo,
    required this.size,
  });

  final HeatmapDay day;
  final int maximo;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final Color color;
    if (day.isFuture) {
      color = scheme.surfaceContainerHighest.withValues(alpha: 0.35);
    } else if (day.completed == 0) {
      color = scheme.surfaceContainerHighest;
    } else {
      final intensidad = maximo <= 0
          ? 0.0
          : (day.completed / maximo).clamp(0.0, 1.0);
      color = Color.lerp(
        scheme.primary.withValues(alpha: 0.35),
        scheme.primary,
        intensidad,
      )!;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size <= 14 ? 3 : 4),
        border: Border.all(
          color: day.isToday
              ? scheme.tertiary
              : scheme.outlineVariant.withValues(
                  alpha: day.completed == 0 && !day.isFuture ? 0.35 : 0,
                ),
          width: day.isToday ? 1.4 : 0.8,
        ),
      ),
    );
  }
}

class _WeekdayCard extends StatelessWidget {
  const _WeekdayCard({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maximo = stats.weekdays.fold<int>(
      1,
      (maximo, dia) => math.max(maximo, dia.activeDays),
    );
    final top = stats.topWeekday;

    return _SectionCard(
      icon: LucideIcons.calendar_days,
      title: context.l10n.statsWeekdayTitle,
      subtitle: context.l10n.statsWeekdaySubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 148,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _WeekdayBar(
                      label: context.l10n.weekdayInitials.split(',')[i % 7],
                      value: stats.weekdays[i].activeDays,
                      maximo: maximo,
                      highlighted: top != null && top.weekday == i + 1,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (top != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(LucideIcons.sparkles, size: 14, color: scheme.secondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.l10n.statsTopDay(
                      context.l10n.day(kDiasSemana[top.weekday - 1]),
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekdayBar extends StatelessWidget {
  const _WeekdayBar({
    required this.label,
    required this.value,
    required this.maximo,
    required this.highlighted,
  });

  final String label;
  final int value;
  final int maximo;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fraccion = maximo <= 0 ? 0.0 : value / maximo;
    final altura = value == 0 ? 4.0 : math.max(8.0, 100 * fraccion);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$value',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: highlighted ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 100,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.5,
                    ),
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: altura),
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeOutCubic,
                  builder: (context, animada, _) => Container(
                    width: double.infinity,
                    height: animada,
                    decoration: BoxDecoration(
                      gradient: highlighted
                          ? LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [scheme.secondary, scheme.primary],
                            )
                          : null,
                      color: highlighted
                          ? null
                          : scheme.primary.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
            color: highlighted ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _BodyPartCard extends StatelessWidget {
  const _BodyPartCard({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visibles = stats.bodyParts.take(6).toList();
    final maximo = stats.bodyParts.isEmpty
        ? 1
        : stats.bodyParts.first.completed;

    return _SectionCard(
      icon: LucideIcons.biceps_flexed,
      title: context.l10n.statsBodyPartTitle,
      subtitle: context.l10n.statsBodyPartSubtitle,
      child: visibles.isEmpty
          ? Text(
              context.l10n.statsBodyPartEmpty,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < visibles.length; i++)
                  _DistributionRow(
                    label: visibles[i].bodyPart.labels.localized(
                      context.l10n.localeName,
                    ),
                    value: visibles[i].completed,
                    maximo: maximo,
                    color: _accentFor(scheme, i),
                    icon: _bodyPartIcon(visibles[i].bodyPart),
                  ),
                if (stats.bodyParts.length > visibles.length)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      context.l10n.statsAndMoreParts(
                        (stats.bodyParts.length - visibles.length).toString(),
                      ),
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _MuscleCard extends StatelessWidget {
  const _MuscleCard({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visibles = stats.muscles.take(8).toList();
    final maximo = stats.muscles.isEmpty ? 1.0 : stats.muscles.first.score;

    return _SectionCard(
      icon: LucideIcons.heart_pulse,
      title: context.l10n.statsMuscleTitle,
      subtitle: context.l10n.statsMuscleSubtitle,
      child: visibles.isEmpty
          ? Text(
              context.l10n.statsMuscleEmpty,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < visibles.length; i++)
                  _DistributionRow(
                    label: visibles[i].muscle.labels.localized(
                      context.l10n.localeName,
                    ),
                    value: visibles[i].score,
                    maximo: maximo,
                    color: _accentFor(scheme, i + 1),
                    valueIsDouble: true,
                  ),
              ],
            ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ejercicios = stats.topExercises;

    return _SectionCard(
      icon: LucideIcons.dumbbell,
      title: context.l10n.statsExercisesTitle,
      subtitle: context.l10n.statsExercisesSubtitle,
      child: ejercicios.isEmpty
          ? Text(
              context.l10n.statsExercisesEmpty,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < ejercicios.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == ejercicios.length - 1 ? 0 : 10,
                    ),
                    child: _ExerciseRow(stat: ejercicios[i]),
                  ),
              ],
            ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({required this.stat});

  final ExerciseStat stat;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ExerciseThumbnail(
            imageAsset: stat.imageAsset,
            size: 46,
            borderRadius: 12,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stat.name == 'Ejercicio personalizado'
                      ? context.l10n.customExercise
                      : ExerciseService.displayName(
                          stat.name,
                          context.l10n.localeName,
                        ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                    height: 1.2,
                  ),
                ),
                if (stat.bodyPart != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    stat.bodyPart!.labels.localized(context.l10n.localeName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${stat.count}×',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterNote extends StatelessWidget {
  const _FooterNote({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final desde = stats.firstDate == null
        ? context.l10n.statsFooterNoHistory(stats.totalCompleted.toString())
        : context.l10n.statsFooterSince(
            stats.totalCompleted.toString(),
            DateFormat(
              context.l10n.dateSincePattern,
              context.l10n.localeName,
            ).format(stats.firstDate!),
          );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(LucideIcons.sparkles, size: 14, color: scheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            desde,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Piezas reutilizables
// ---------------------------------------------------------------------------

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: scheme.primary),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                        height: 1.2,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _DistributionRow extends StatelessWidget {
  const _DistributionRow({
    required this.label,
    required this.value,
    required this.maximo,
    required this.color,
    this.icon,
    this.valueIsDouble = false,
  });

  final String label;
  final num value;
  final num maximo;
  final Color color;
  final IconData? icon;
  final bool valueIsDouble;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fraccion = maximo <= 0 ? 0.0 : (value / maximo).clamp(0.0, 1.0);
    final texto = valueIsDouble
        ? _formatScore(value.toDouble())
        : '${value.toInt()}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                texto,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 8,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: fraccion.toDouble()),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, animada, _) => Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(color: scheme.surfaceContainerHighest),
                    ),
                    FractionallySizedBox(
                      widthFactor: animada,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [color, color.withValues(alpha: 0.55)],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusView extends StatelessWidget {
  const _StatusView({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(28, 48, 28, kDockClearance),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Icon(icon, size: 42, color: scheme.primary),
              ),
              const SizedBox(height: 22),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: Icon(actionIcon ?? LucideIcons.arrow_up_right),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Utilidades
// ---------------------------------------------------------------------------

Color _accentFor(ColorScheme scheme, int index) {
  switch (index % 3) {
    case 1:
      return scheme.secondary;
    case 2:
      return scheme.tertiary;
    default:
      return scheme.primary;
  }
}

String _formatScore(double value) {
  return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
}

IconData _bodyPartIcon(BodyPart part) {
  return switch (part) {
    BodyPart.back => LucideIcons.move_up,
    BodyPart.chest => LucideIcons.heart_pulse,
    BodyPart.core => LucideIcons.target,
    BodyPart.fullBody => LucideIcons.person_standing,
    BodyPart.lowerArms => LucideIcons.hand,
    BodyPart.lowerLegs => LucideIcons.footprints,
    BodyPart.shoulders => LucideIcons.arrow_up,
    BodyPart.upperArms => LucideIcons.biceps_flexed,
    BodyPart.upperLegs => LucideIcons.weight,
  };
}
