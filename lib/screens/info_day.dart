import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:gym_hub/constants.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/ruta/app_transitions.dart';
import 'package:gym_hub/ruta/rutas.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/services/firebase_paths.dart';
import 'package:gym_hub/services/history_service.dart';
import 'package:gym_hub/services/routines_service.dart';
import 'package:gym_hub/widgets/exercise_preview.dart';
import 'package:intl/intl.dart';

import '../widgets/day_banner.dart';

enum _AccionEjercicio { editar, eliminar }

class InfoDayScreen extends StatefulWidget {
  const InfoDayScreen({
    super.key,
    required this.dayName,
    this.initialIsRestDay = false,
  });

  final String dayName;
  final bool initialIsRestDay;

  @override
  State<InfoDayScreen> createState() => _InfoDayScreenState();
}

class _InfoDayScreenState extends State<InfoDayScreen> {
  /// Cada día de semana apunta a su fecha real dentro de la semana actual.
  late final DateTime _date = FirebasePaths.dateForDay(widget.dayName);

  late final Stream<DayRoutine> _routineStream = RoutinesService.watchDay(
    widget.dayName,
  );
  late final Stream<Set<String>> _historyStream = HistoryService.watchDay(
    _date,
  );

  @override
  void initState() {
    super.initState();
    // Precarga el catálogo para abrir los detalles sin demora al tocar un
    // ejercicio. Si falla, la ficha muestra igual los datos guardados.
    unawaited(
      ExerciseService.load()
          .then((_) {
            if (mounted) setState(() {});
          })
          .catchError((_) {}),
    );
  }

  String get _fechaLegible {
    final texto = DateFormat(
      context.l10n.dateFullPattern,
      context.l10n.localeName,
    ).format(_date);
    return texto[0].toUpperCase() + texto.substring(1);
  }

  Future<void> _setCompleted(RoutineExercise exercise, bool completed) {
    return HistoryService.setExerciseCompleted(
      date: _date,
      dayName: widget.dayName,
      exerciseId: exercise.storageId,
      completed: completed,
    );
  }

  Future<void> _setRestDay(bool isRestDay) async {
    try {
      await RoutinesService.setRestDay(widget.dayName, isRestDay);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.infoRestUpdateError(e.toString()))),
      );
    }
  }

  /// Muestra la ficha del ejercicio. Si existe en el catálogo abre la vista
  /// completa; si fue agregado manualmente, muestra sus datos guardados.
  Future<void> _verDetalle(RoutineExercise exercise) async {
    try {
      await ExerciseService.load();
    } catch (_) {
      // Sin catálogo seguimos con el detalle básico.
    }
    if (!mounted) return;

    final summary = ExerciseService.findByName(exercise.name);
    if (summary != null) {
      await showExercisePreviewSummary(context, summary, allowSelect: false);
      return;
    }

    final scheme = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) =>
          _SavedExerciseSheet(exercise: exercise, dayName: widget.dayName),
    );
  }

  Future<void> _mostrarOpciones(
    RoutineExercise exercise,
    int index,
    ContainerTransformOrigin? origin,
  ) async {
    final scheme = Theme.of(context).colorScheme;

    final accion = await showModalBottomSheet<_AccionEjercicio>(
      context: context,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.secondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              ExerciseService.displayName(
                exercise.name,
                context.l10n.localeName,
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.infoRoutineOf(context.l10n.day(widget.dayName)),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.edit, color: scheme.primary),
              title: Text(context.l10n.infoEdit),
              onTap: () => Navigator.pop(sheetContext, _AccionEjercicio.editar),
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: scheme.primary),
              title: Text(context.l10n.infoDelete),
              onTap: () =>
                  Navigator.pop(sheetContext, _AccionEjercicio.eliminar),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(sheetContext),
              child: Text(context.l10n.cancel),
            ),
          ],
        ),
      ),
    );

    if (accion == null || !mounted) return;

    switch (accion) {
      case _AccionEjercicio.editar:
        final guardado = await pushContainerTransformWithOrigin<bool>(
          context,
          Rutas.editarEjercicio(widget.dayName, index),
          extra: exercise,
          origin: origin,
        );
        if (guardado == true && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.infoExerciseUpdated)),
          );
        }
      case _AccionEjercicio.eliminar:
        try {
          await RoutinesService.removeExercise(widget.dayName, index);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.infoExerciseDeleted)),
          );
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.infoDeleteError(e.toString()))),
          );
        }
    }
  }

  Future<void> _copiarRutina(List<RoutineExercise> exercises) async {
    final scheme = Theme.of(context).colorScheme;

    final seleccionados = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (_) => _CopyRoutineSheet(
        sourceDay: widget.dayName,
        exerciseCount: exercises.length,
      ),
    );

    if (seleccionados == null || seleccionados.isEmpty || !mounted) return;

    final conRutina = <String>[];
    for (final day in seleccionados) {
      final routine = await RoutinesService.getDay(day);
      if (routine.exercises.isNotEmpty || routine.isRestDay) {
        conRutina.add(day);
      }
    }
    if (!mounted) return;

    if (conRutina.isNotEmpty) {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: scheme.surface,
          title: Text(context.l10n.infoReplaceTitle),
          content: Text(
            (conRutina.length == 1
                ? context.l10n.infoReplaceBodyOne
                : context.l10n.infoReplaceBodyMany)(
              conRutina.map(context.l10n.day).join(', '),
              context.l10n.day(widget.dayName),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(context.l10n.infoReplace),
            ),
          ],
        ),
      );
      if (confirmar != true) return;
    }

    try {
      await RoutinesService.copyRoutineToDays(
        sourceDay: widget.dayName,
        targetDays: seleccionados,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (seleccionados.length == 1
                ? context.l10n.infoCopiedToOne
                : context.l10n.infoCopiedToMany)(
              seleccionados.length.toString(),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.infoCopyError(e.toString()))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<DayRoutine>(
      stream: _routineStream,
      builder: (context, routineSnapshot) {
        final isRestDay =
            routineSnapshot.data?.isRestDay ?? widget.initialIsRestDay;
        final accentColor = isRestDay ? scheme.tertiary : scheme.primary;
        final accentForeground = isRestDay
            ? scheme.onTertiary
            : scheme.onPrimary;
        final exercises =
            routineSnapshot.data?.exercises ?? const <RoutineExercise>[];

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: accentColor,
            foregroundColor: accentForeground,
            actions: [
              IconButton(
                icon: const Icon(Icons.copy_all),
                tooltip: context.l10n.copyRoutineTitle,
                onPressed: exercises.isEmpty || isRestDay
                    ? null
                    : () => _copiarRutina(exercises),
              ),
            ],
          ),
          floatingActionButton: isRestDay
              ? null
              : Builder(
                  builder: (fabContext) => FloatingActionButton(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    shape: const CircleBorder(),
                    onPressed: () async {
                      await pushContainerTransform<void>(
                        fabContext,
                        Rutas.agregarEjercicio(widget.dayName),
                        borderRadius: BorderRadius.circular(28),
                        color: scheme.primary,
                      );
                    },
                    child: const Icon(LucideIcons.plus, size: 32),
                  ),
                ),
          body: Column(
            children: [
              DayBanner(
                title: context.l10n.day(widget.dayName),
                color: accentColor,
                foregroundColor: accentForeground,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _fechaLegible,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              _RestDayToggle(isRestDay: isRestDay, onChanged: _setRestDay),
              Expanded(
                child: _buildBody(
                  routineSnapshot: routineSnapshot,
                  isRestDay: isRestDay,
                  accentColor: accentColor,
                  exercises: exercises,
                ),
              ),
              if (!isRestDay && exercises.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12, right: 70),
                  child: Text(
                    exercises.length > 1
                        ? context.l10n.reorderHint
                        : context.l10n.infoHoldHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required AsyncSnapshot<DayRoutine> routineSnapshot,
    required bool isRestDay,
    required Color accentColor,
    required List<RoutineExercise> exercises,
  }) {
    if (routineSnapshot.connectionState == ConnectionState.waiting &&
        !routineSnapshot.hasData) {
      return Center(child: CircularProgressIndicator(color: accentColor));
    }
    if (routineSnapshot.hasError) {
      return _Error(message: '${routineSnapshot.error}');
    }
    if (isRestDay) {
      return _RestDayEmptyState(exerciseCount: exercises.length);
    }

    return StreamBuilder<Set<String>>(
      stream: _historyStream,
      builder: (context, historySnapshot) {
        if (historySnapshot.hasError) {
          return _Error(message: '${historySnapshot.error}');
        }
        if (historySnapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: accentColor));
        }

        final completed = historySnapshot.data ?? const <String>{};

        return ReorderableListView.builder(
          buildDefaultDragHandles: false,
          proxyDecorator: (child, index, animation) =>
              Material(type: MaterialType.transparency, child: child),
          onReorderItem: (from, to) async {
            if (from == to) return;
            try {
              await RoutinesService.moveExercise(
                widget.dayName,
                from,
                to,
                exercises.map((e) => e.storageId).toList(),
              );
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.l10n.reorderError)),
                );
              }
            }
          },
          padding: const EdgeInsets.only(top: 10, bottom: 100),
          itemCount: exercises.length,
          itemBuilder: (context, index) {
            final exercise = exercises[index];
            final id = exercise.storageId;
            final occurrence = exercises
                .take(index)
                .where((e) => e.storageId == id)
                .length;
            return _ExercisePill(
              key: ValueKey((id, occurrence)),
              dragIndex: exercises.length > 1 ? index : null,
              exercise: exercise,
              completed: completed.contains(exercise.storageId),
              onChanged: (value) => _setCompleted(exercise, value ?? false),
              onTap: () => _verDetalle(exercise),
              onLongPress: (origin) =>
                  _mostrarOpciones(exercise, index, origin),
            );
          },
        );
      },
    );
  }
}

class _CopyRoutineSheet extends StatefulWidget {
  const _CopyRoutineSheet({
    required this.sourceDay,
    required this.exerciseCount,
  });

  final String sourceDay;
  final int exerciseCount;

  @override
  State<_CopyRoutineSheet> createState() => _CopyRoutineSheetState();
}

class _CopyRoutineSheetState extends State<_CopyRoutineSheet> {
  final Set<String> _seleccionados = {};
  Map<String, DayRoutine> _rutinas = {};
  bool _cargando = true;

  List<String> get _dias =>
      kDiasSemana.where((day) => day != widget.sourceDay).toList();

  @override
  void initState() {
    super.initState();
    _cargarRutinas();
  }

  Future<void> _cargarRutinas() async {
    final rutinas = <String, DayRoutine>{};
    for (final day in _dias) {
      rutinas[day] = await RoutinesService.getDay(day);
    }
    if (!mounted) return;
    setState(() {
      _rutinas = rutinas;
      _cargando = false;
    });
  }

  void _alternarTodos() {
    setState(() {
      if (_seleccionados.length == _dias.length) {
        _seleccionados.clear();
      } else {
        _seleccionados
          ..clear()
          ..addAll(_dias);
      }
    });
  }

  String _descripcion(DayRoutine? routine) {
    if (routine == null) return context.l10n.copyNoExercises;
    if (routine.isRestDay) return context.l10n.restDayTitle;
    final total = routine.exercises.length;
    if (total == 0) return context.l10n.copyNoExercises;
    return total == 1
        ? context.l10n.copyOneExercise
        : context.l10n.copyManyExercises(total.toString());
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final altoLista = MediaQuery.sizeOf(context).height * 0.45;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.secondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.copyRoutineTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.exerciseCount == 1
                ? context.l10n.copyRoutineSubtitleOne(
                    context.l10n.day(widget.sourceDay),
                  )
                : context.l10n.copyRoutineSubtitleMany(
                    widget.exerciseCount.toString(),
                    context.l10n.day(widget.sourceDay),
                  ),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          if (_cargando)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(color: scheme.primary),
              ),
            )
          else ...[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _alternarTodos,
                child: Text(
                  _seleccionados.length == _dias.length
                      ? context.l10n.copyClearAll
                      : context.l10n.copySelectAll,
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: altoLista),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final day in _dias)
                    CheckboxListTile(
                      value: _seleccionados.contains(day),
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _seleccionados.add(day);
                          } else {
                            _seleccionados.remove(day);
                          }
                        });
                      },
                      activeColor: scheme.primary,
                      checkColor: scheme.onPrimary,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        context.l10n.day(day),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        _descripcion(_rutinas[day]),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _seleccionados.isEmpty
                  ? null
                  : () =>
                        Navigator.pop(context, Set<String>.of(_seleccionados)),
              icon: const Icon(Icons.copy_all),
              label: Text(
                _seleccionados.isEmpty
                    ? context.l10n.copyPickDays
                    : context.l10n.copyToCount(
                        _seleccionados.length.toString(),
                        context.l10n.daysWord(_seleccionados.length),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RestDayToggle extends StatelessWidget {
  const _RestDayToggle({required this.isRestDay, required this.onChanged});

  final bool isRestDay;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rest = scheme.tertiary;
    final restDark = scheme.onTertiaryContainer;
    final restLight = scheme.tertiaryContainer;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: InkWell(
        onTap: () => onChanged(!isRestDay),
        borderRadius: BorderRadius.circular(30),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: isRestDay ? restLight : scheme.surface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isRestDay ? rest : scheme.outlineVariant,
              width: 2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                LucideIcons.moon,
                size: 22,
                color: isRestDay ? restDark : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.restDayTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isRestDay ? restDark : scheme.onSurface,
                      ),
                    ),
                    Text(
                      isRestDay
                          ? context.l10n.restDayToggleOn
                          : context.l10n.restDayToggleOff,
                      style: TextStyle(
                        fontSize: 12,
                        color: isRestDay
                            ? restDark.withValues(alpha: 0.8)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: isRestDay,
                onChanged: onChanged,
                activeThumbColor: scheme.onTertiary,
                activeTrackColor: rest,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RestDayEmptyState extends StatelessWidget {
  const _RestDayEmptyState({required this.exerciseCount});

  final int exerciseCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rest = scheme.tertiary;
    final restDark = scheme.onTertiaryContainer;
    final restLight = scheme.tertiaryContainer;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
            color: restLight,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: rest, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(color: rest, shape: BoxShape.circle),
                child: Icon(
                  LucideIcons.moon,
                  size: 34,
                  color: scheme.onTertiary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.restDayTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: restDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.restDayBody,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, height: 1.4, color: restDark),
              ),
              if (exerciseCount > 0) ...[
                const SizedBox(height: 14),
                Text(
                  exerciseCount == 1
                      ? context.l10n.restDaySavedOne
                      : context.l10n.restDaySavedMany(exerciseCount.toString()),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: restDark.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          context.l10n.infoLoadRoutineError(message),
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.error),
        ),
      ),
    );
  }
}

class _ExercisePill extends StatelessWidget {
  const _ExercisePill({
    required super.key,
    required this.dragIndex,
    required this.exercise,
    required this.completed,
    required this.onChanged,
    required this.onTap,
    required this.onLongPress,
  });

  final RoutineExercise exercise;
  final bool completed;
  final int? dragIndex;
  final ValueChanged<bool?> onChanged;
  final VoidCallback onTap;
  final void Function(ContainerTransformOrigin? origin) onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final imageSize =
        MediaQuery.sizeOf(context).width < 380 && dragIndex != null
        ? 46.0
        : 70.0;
    final foreground = completed ? scheme.onPrimaryContainer : scheme.primary;
    final cardColor = completed ? scheme.primaryContainer : scheme.surface;

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Builder(
        builder: (pillContext) => GestureDetector(
          onTap: onTap,
          onLongPress: () {
            final origin = ContainerTransformOrigin.fromContext(
              pillContext,
              borderRadius: BorderRadius.circular(50),
              color: cardColor,
              borderColor: scheme.primary,
              borderWidth: 4,
            );
            onLongPress(origin);
          },
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 360,
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: scheme.primary, width: 4),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                children: [
                  Checkbox(
                    value: completed,
                    onChanged: onChanged,
                    activeColor: scheme.primary,
                    checkColor: scheme.onPrimary,
                    side: BorderSide(color: scheme.primary, width: 2),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ExerciseService.displayName(
                            exercise.name,
                            context.l10n.localeName,
                          ),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: foreground,
                            decoration: completed
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          exercise.isTimed
                              ? context.l10n.exerciseSetsDuration(
                                  _formatExerciseDuration(
                                    context.l10n,
                                    exercise.durationSeconds!,
                                  ),
                                  exercise.series.toString(),
                                )
                              : context.l10n.exerciseSetsReps(
                                  exercise.reps.toString(),
                                  exercise.series.toString(),
                                ),
                          style: TextStyle(fontSize: 14, color: foreground),
                        ),
                      ],
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(35),
                    child: exercise.image == null
                        ? SizedBox(
                            width: imageSize,
                            height: imageSize,
                            child: Icon(
                              LucideIcons.dumbbell,
                              size: 34,
                              color: scheme.secondary,
                            ),
                          )
                        : Image.asset(
                            exercise.image!,
                            width: imageSize,
                            height: imageSize,
                            fit: BoxFit.cover,
                          ),
                  ),
                  if (dragIndex != null)
                    ReorderableDragStartListener(
                      index: dragIndex!,
                      child: SizedBox.square(
                        dimension: 48,
                        child: Icon(
                          Icons.drag_handle_rounded,
                          color: foreground,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ficha para ejercicios agregados a mano que no están en el catálogo.
class _SavedExerciseSheet extends StatelessWidget {
  const _SavedExerciseSheet({required this.exercise, required this.dayName});

  final RoutineExercise exercise;
  final String dayName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final prescription = exercise.isTimed
        ? context.l10n.exerciseSetsDuration(
            _formatExerciseDuration(context.l10n, exercise.durationSeconds!),
            exercise.series.toString(),
          )
        : context.l10n.exerciseSetsReps(
            exercise.reps.toString(),
            exercise.series.toString(),
          );

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.secondary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: exercise.image == null
                      ? Container(
                          color: scheme.primary.withValues(alpha: 0.06),
                          child: Icon(
                            LucideIcons.dumbbell,
                            size: 64,
                            color: scheme.secondary,
                          ),
                        )
                      : Image.asset(
                          exercise.image!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: scheme.primary.withValues(alpha: 0.06),
                            child: Icon(
                              LucideIcons.dumbbell,
                              size: 64,
                              color: scheme.secondary,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                ExerciseService.displayName(
                  exercise.name,
                  context.l10n.localeName,
                ),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SavedMetaChip(
                    icon: LucideIcons.calendar,
                    label: context.l10n.day(dayName),
                  ),
                  _SavedMetaChip(
                    icon: exercise.isTimed
                        ? LucideIcons.timer
                        : LucideIcons.repeat,
                    label: prescription,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                context.l10n.savedExerciseNoInstructions,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedMetaChip extends StatelessWidget {
  const _SavedMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatExerciseDuration(AppLocalizations l, int totalSeconds) {
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final parts = <String>[
    if (hours > 0) l.durationHours(hours.toString()),
    if (minutes > 0) l.durationMinutes(minutes.toString()),
    if (seconds > 0 || (hours == 0 && minutes == 0))
      l.durationSeconds(seconds.toString()),
  ];
  return parts.join(' ');
}
