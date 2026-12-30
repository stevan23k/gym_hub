import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day.dart';
import 'package:gym_hub/models/exercise_filters.dart';
import 'package:gym_hub/models/exercise_summary.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/services/routines_service.dart';
import 'package:gym_hub/widgets/custom_button.dart';
import 'package:gym_hub/widgets/custom_text_field.dart';
import 'package:gym_hub/widgets/exercise_filter_button.dart';

class EditExerciseScreen extends StatefulWidget {
  const EditExerciseScreen({
    super.key,
    required this.dayName,
    required this.index,
    required this.exercise,
  });

  final String dayName;
  final int index;
  final RoutineExercise exercise;

  @override
  State<EditExerciseScreen> createState() => _EditExerciseScreenState();
}

class _EditExerciseScreenState extends State<EditExerciseScreen> {
  late final TextEditingController _exerciseController = TextEditingController(
    text: widget.exercise.name,
  );
  late final TextEditingController _seriesController = TextEditingController(
    text: widget.exercise.series.toString(),
  );
  late final TextEditingController _repsController = TextEditingController(
    text: widget.exercise.reps.toString(),
  );
  late final int _initialDuration = widget.exercise.durationSeconds ?? 0;
  late bool _porTiempo = widget.exercise.isTimed;
  late final TextEditingController _minutesController = TextEditingController(
    text: _porTiempo ? '${_initialDuration ~/ 60}' : '',
  );
  late final TextEditingController _secondsController = TextEditingController(
    text: _porTiempo ? '${_initialDuration % 60}' : '',
  );

  ExerciseFilters _filters = ExerciseFilters();
  ExerciseSummary? _selected;
  String? _imagePath;
  bool _buscando = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _imagePath = widget.exercise.image;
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
    await ExerciseService.load();
    if (!mounted) return;
    if (!_buscando) {
      _selected = ExerciseService.findByName(widget.exercise.name);
      if (_selected != null) {
        _exerciseController.text = _selected!.nameFor(context.l10n.localeName);
      }
    }
    setState(() {});
  }

  String get _query => _exerciseController.text.trim();

  // El nombre guardado no limita la búsqueda de un reemplazo.
  String get _searchText => _buscando ? _query : '';
  bool _showAlternatives = false;

  List<ExerciseSummary> get _results {
    if (!_showAlternatives) return const [];
    return ExerciseService.search(_searchText, filters: _filters);
  }

  void _select(ExerciseSummary exercise) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = exercise;
      _buscando = false;
      _showAlternatives = false;
      _exerciseController.text = exercise.nameFor(context.l10n.localeName);
      _imagePath = exercise.imageAsset;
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

  Future<void> _guardar() async {
    final name = _selected?.nameEs ?? _query;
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
      await RoutinesService.updateExercise(
        widget.dayName,
        widget.index,
        RoutineExercise(
          id: widget.exercise.storageId,
          name: name,
          series: series,
          reps: reps ?? 0,
          durationSeconds: duration,
          image: _imagePath,
        ),
      );
      if (mounted) context.pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.errorSave(e.toString()))),
      );
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  Widget _buildResults(List<ExerciseSummary> results) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      constraints: const BoxConstraints(maxHeight: 240),
      child: Material(
        color: scheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
          side: BorderSide(color: scheme.outlineVariant, width: 2),
        ),
        child: ListView.builder(
          key: ValueKey((_searchText, _filters)),
          shrinkWrap: true,
          primary: false,
          itemCount: results.length,
          itemBuilder: (context, index) {
            final exercise = results[index];
            return ListTile(
              title: Text(exercise.nameFor(context.l10n.localeName)),
              onTap: () => _select(exercise),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final results = _results;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          context.l10n.editExerciseTitle,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: scheme.onPrimary,
          ),
        ),
        elevation: 0,
        backgroundColor: scheme.primary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 20),
              child: Text(
                context.l10n.day(widget.dayName),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _exerciseController,
                    onChanged: (_) => setState(() {
                      _selected = null;
                      _buscando = true;
                      _showAlternatives =
                          _query.isNotEmpty || _filters.count > 0;
                    }),
                    label: context.l10n.exercise,
                  ),
                ),
                const SizedBox(width: 8),
                ExerciseFilterButton(
                  filters: _filters,
                  query: _searchText,
                  onChanged: (value) => setState(() {
                    _filters = value;
                    _showAlternatives =
                        _searchText.isNotEmpty || value.count > 0;
                  }),
                ),
              ],
            ),
            if (_showAlternatives && results.isEmpty && _filters.count > 0)
              Text(context.l10n.noExercisesFound),
            if (results.isNotEmpty) _buildResults(results),
            const SizedBox(height: 6),
            Text(
              context.l10n.editSearchHint,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 15),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(context.l10n.repsSegment),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(context.l10n.timeSegment),
                ),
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
            const SizedBox(height: 20),
            Container(
              height: 180,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: scheme.outlineVariant, width: 2),
                color: scheme.surface,
              ),
              child: _imagePath == null
                  ? Center(
                      child: Icon(
                        LucideIcons.dumbbell,
                        size: 60,
                        color: scheme.secondary,
                      ),
                    )
                  : Image.asset(_imagePath!, fit: BoxFit.cover),
            ),
            const SizedBox(height: 25),
            CustomButton(
              text: _guardando ? context.l10n.saving : context.l10n.saveChanges,
              onPressed: _guardando ? () {} : () => _guardar(),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
