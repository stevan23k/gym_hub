import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/models/exercise_enums.dart';
import 'package:gym_hub/models/exercise_filters.dart';
import 'package:gym_hub/models/exercise_summary.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/services/routines_service.dart';
import 'package:gym_hub/widgets/custom_button.dart';
import 'package:gym_hub/widgets/custom_text_field.dart';
import 'package:gym_hub/widgets/exercise_filter_button.dart';
import 'package:gym_hub/widgets/exercise_preview.dart';

class AddExerciseScreen extends StatefulWidget {
  const AddExerciseScreen({super.key, required this.dayName});

  final String dayName;

  @override
  State<AddExerciseScreen> createState() => _AddExerciseScreenState();
}

class _AddExerciseScreenState extends State<AddExerciseScreen> {
  static const int _ejerciciosPorPagina = 40;

  final TextEditingController _exerciseController = TextEditingController();
  final TextEditingController _seriesController = TextEditingController();
  final TextEditingController _repsController = TextEditingController();
  final TextEditingController _minutesController = TextEditingController();
  final TextEditingController _secondsController = TextEditingController();

  ExerciseFilters _filters = ExerciseFilters();
  ExerciseSummary? _selected;
  String? _customName;
  String? _loadError;
  bool _loading = true;
  bool _guardando = false;
  bool _cargandoMas = false;
  bool _porTiempo = false;
  int _visibles = _ejerciciosPorPagina;

  @override
  void initState() {
    super.initState();
    _loadExercises();
  }

  @override
  void dispose() {
    _exerciseController.dispose();
    _seriesController.dispose();
    _repsController.dispose();
    _minutesController.dispose();
    _secondsController.dispose();
    super.dispose();
  }

  Future<void> _loadExercises() async {
    try {
      await ExerciseService.load();
    } catch (e) {
      _loadError = '$e';
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  String get _query => _exerciseController.text.trim();

  bool get _showingForm => _selected != null || _customName != null;

  String get _exerciseName => _selected?.nameEs ?? _customName ?? _query;

  String? get _image => _selected?.imageAsset;

  void _select(ExerciseSummary exercise) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = exercise;
      _customName = null;
      _exerciseController.text = exercise.nameFor(context.l10n.localeName);
    });
  }

  void _useCustom(String name) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = null;
      _customName = name;
      _exerciseController.text = name;
    });
  }

  void _changeExercise() {
    setState(() {
      _selected = null;
      _customName = null;
      _visibles = _ejerciciosPorPagina;
      _exerciseController.clear();
    });
  }

  Future<void> _openPreview(ExerciseSummary exercise) async {
    final use = await showExercisePreviewSummary(context, exercise);
    if (use == true && mounted) _select(exercise);
  }

  void _reiniciarBusqueda() {
    _exerciseController.clear();
    setState(() {
      _selected = null;
      _customName = null;
      _visibles = _ejerciciosPorPagina;
      _cargandoMas = false;
    });
  }

  /// Pide la siguiente página cuando el usuario llega al final de la lista.
  void _cargarMasSiHaceFalta(int total) {
    if (_cargandoMas || _visibles >= total) return;
    _cargandoMas = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _visibles = (_visibles + _ejerciciosPorPagina).clamp(0, total);
        _cargandoMas = false;
      });
    });
  }

  int? _positiveInt(TextEditingController controller) {
    final value = int.tryParse(controller.text.trim());
    return value == null || value <= 0 ? null : value;
  }

  int? _durationSeconds() {
    final minutesText = _minutesController.text.trim();
    final secondsText = _secondsController.text.trim();
    if (minutesText.isEmpty && secondsText.isEmpty) return null;

    final minutes = int.tryParse(minutesText) ?? 0;
    final seconds = int.tryParse(secondsText) ?? 0;
    final total = minutes * 60 + seconds;
    return total > 0 ? total : null;
  }

  Future<void> _add() async {
    final name = _exerciseName.trim();
    final series = _positiveInt(_seriesController);
    final duration = _porTiempo ? _durationSeconds() : null;
    final reps = _porTiempo ? 0 : _positiveInt(_repsController);
    final faltaCantidad = _porTiempo ? duration == null : reps == null;
    if (name.isEmpty || series == null || faltaCantidad) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _porTiempo
                ? context.l10n.errorCompleteTimed
                : context.l10n.errorCompleteReps,
          ),
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      await RoutinesService.addExercise(
        widget.dayName,
        RoutineExercise(
          name: name,
          series: series,
          reps: reps ?? 0,
          durationSeconds: duration,
          image: _image,
        ),
      );
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.errorSaveRoutine(e.toString()))),
      );
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  Widget _buildDayTitle() {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 16),
      child: Text(
        context.l10n.day(widget.dayName),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.bold,
          color: scheme.primary,
        ),
      ),
    );
  }

  void _applyFilters(ExerciseFilters value) {
    setState(() {
      _filters = value;
      _visibles = _ejerciciosPorPagina;
      _cargandoMas = false;
    });
  }

  Widget _buildBrowser() {
    final scheme = Theme.of(context).colorScheme;
    final query = _query;
    final results = ExerciseService.search(query, filters: _filters);
    final showCustom =
        _filters.count == 0 &&
        query.isNotEmpty &&
        ExerciseService.findByName(query) == null;
    final visibles = results.take(_visibles).toList();
    final hayMas = visibles.length < results.length;
    final itemCount = visibles.length + (showCustom ? 1 : 0) + (hayMas ? 1 : 0);

    return Column(
      children: [
        _buildDayTitle(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: Row(
            children: [
              Expanded(
                child: CustomTextField(
                  controller: _exerciseController,
                  onChanged: (_) => setState(() {
                    _selected = null;
                    _customName = null;
                    _visibles = _ejerciciosPorPagina;
                    _cargandoMas = false;
                  }),
                  label: context.l10n.searchExercise,
                  suffixIcon: query.isEmpty
                      ? Icon(LucideIcons.search, color: scheme.secondary)
                      : IconButton(
                          tooltip: context.l10n.clearSearch,
                          onPressed: _reiniciarBusqueda,
                          icon: Icon(LucideIcons.x, color: scheme.primary),
                        ),
                ),
              ),
              const SizedBox(width: 8),
              ExerciseFilterButton(
                filters: _filters,
                query: query,
                onChanged: _applyFilters,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(25, 16, 25, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  query.isEmpty && _filters.count == 0
                      ? context.l10n.allExercises
                      : context.l10n.searchResults,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: scheme.primary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${results.length}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(25, 4, 25, 8),
          child: Text(
            context.l10n.tapToChoose,
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: results.isEmpty && !showCustom
              ? _buildEmpty()
              : ListView.builder(
                  key: ValueKey((query, _filters)),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(25, 4, 25, 24),
                  itemCount: itemCount,
                  itemBuilder: (context, index) {
                    if (showCustom && index == 0) {
                      return _buildCustomTile(query);
                    }
                    final resultIndex = index - (showCustom ? 1 : 0);
                    if (resultIndex >= visibles.length) {
                      _cargarMasSiHaceFalta(results.length);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      );
                    }
                    final exercise = visibles[resultIndex];
                    return ExerciseListTile(
                      exercise: exercise,
                      onTap: () => _select(exercise),
                      onPreview: () => _openPreview(exercise),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCustomTile(String name) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _useCustom(name),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: scheme.secondary.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(LucideIcons.plus, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.useCustomName(name),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.customExercise,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevron_right, color: scheme.secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.search, size: 54, color: scheme.secondary),
            const SizedBox(height: 16),
            Text(
              context.l10n.noExercisesFound,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            if (_filters.count > 0)
              TextButton(
                onPressed: () => _applyFilters(ExerciseFilters()),
                child: Text(context.l10n.filtersClear),
              )
            else
              Text(
                context.l10n.tryAnotherName,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    final scheme = Theme.of(context).colorScheme;
    final exercise = _selected;

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(horizontal: 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDayTitle(),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: scheme.outlineVariant, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 190,
                  child: _image == null
                      ? Center(
                          child: Icon(
                            LucideIcons.dumbbell,
                            size: 60,
                            color: scheme.secondary,
                          ),
                        )
                      : Image.asset(
                          _image!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(
                            child: Icon(
                              LucideIcons.dumbbell,
                              size: 60,
                              color: scheme.secondary,
                            ),
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise?.nameFor(context.l10n.localeName) ??
                            _exerciseName,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        exercise == null
                            ? context.l10n.customExercise
                            : '${exercise.bodyPart.labels.localized(context.l10n.localeName)} · '
                                  '${exercise.equipment?.labels.localized(context.l10n.localeName) ?? context.l10n.bodyweight}',
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (exercise != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          exercise.difficulty.labels.localized(
                            context.l10n.localeName,
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: scheme.secondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              TextButton.icon(
                onPressed: _changeExercise,
                style: TextButton.styleFrom(foregroundColor: scheme.primary),
                icon: const Icon(LucideIcons.arrow_left, size: 18),
                label: Text(context.l10n.change),
              ),
              const Spacer(),
              if (exercise != null)
                TextButton.icon(
                  onPressed: () => showExercisePreviewSummary(
                    context,
                    exercise,
                    allowSelect: false,
                  ),
                  style: TextButton.styleFrom(foregroundColor: scheme.primary),
                  icon: const Icon(LucideIcons.eye, size: 18),
                  label: Text(context.l10n.viewDetails),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: Text(context.l10n.repsSegment),
              ),
              ButtonSegment(value: true, label: Text(context.l10n.timeSegment)),
            ],
            selected: {_porTiempo},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                setState(() => _porTiempo = selection.first),
          ),
          const SizedBox(height: 16),
          if (_porTiempo) ...[
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _seriesController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    label: context.l10n.sets,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CustomTextField(
                    controller: _minutesController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    label: context.l10n.minutes,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CustomTextField(
                    controller: _secondsController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    label: context.l10n.seconds,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.durationHint,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _seriesController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    label: context.l10n.sets,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: CustomTextField(
                    controller: _repsController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    label: context.l10n.repsSegment,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 25),
          CustomButton(
            text: _guardando ? context.l10n.saving : context.l10n.add,
            onPressed: _guardando ? () {} : () => _add(),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          context.l10n.addExerciseTitle,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: scheme.onPrimary,
          ),
        ),
        elevation: 0,
        backgroundColor: scheme.primary,
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: scheme.primary))
          : _loadError != null
          ? _buildLoadError()
          : _showingForm
          ? _buildForm()
          : _buildBrowser(),
    );
  }

  Widget _buildLoadError() {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          context.l10n.errorLoadExercises(_loadError!),
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.error),
        ),
      ),
    );
  }
}
