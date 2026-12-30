import 'package:flutter/material.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/exercise_enums.dart';
import 'package:gym_hub/models/exercise_filters.dart';
import 'package:gym_hub/models/exercise_summary.dart';
import 'package:gym_hub/services/exercise_service.dart';

class ExerciseFilterButton extends StatelessWidget {
  const ExerciseFilterButton({
    super.key,
    required this.filters,
    required this.query,
    required this.onChanged,
  });

  final ExerciseFilters filters;
  final String query;
  final ValueChanged<ExerciseFilters> onChanged;

  @override
  Widget build(BuildContext context) {
    final active = filters.count > 0;
    return IconButton.filledTonal(
      tooltip: context.l10n.filtersTitle,
      isSelected: active,
      icon: Badge.count(
        count: filters.count,
        isLabelVisible: active,
        child: const Icon(Icons.tune_rounded),
      ),
      onPressed: ExerciseService.cargado
          ? () async {
              FocusScope.of(context).unfocus();
              final result = await showModalBottomSheet<ExerciseFilters>(
                context: context,
                useSafeArea: true,
                isScrollControlled: true,
                builder: (_) => _FilterSheet(
                  initial: filters,
                  candidates: ExerciseService.search(query),
                ),
              );
              if (context.mounted && result != null) onChanged(result);
            }
          : null,
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial, required this.candidates});

  final ExerciseFilters initial;
  final List<ExerciseSummary> candidates;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late ExerciseFilters draft = ExerciseFilters.copy(widget.initial);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final code = l.localeName;
    final count = widget.candidates.where(draft.matches).length;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: .94,
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.filtersTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: draft.count == 0 && !draft.primaryOnly
                          ? null
                          : () => setState(() => draft = ExerciseFilters()),
                      child: Text(l.filtersClear),
                    ),
                    const CloseButton(),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    _group(
                      l.filtersPart,
                      Icons.accessibility_new,
                      BodyPart.values,
                      draft.parts,
                      (part) => part.labels.localized(code),
                    ),
                    _group(
                      l.filtersMuscles,
                      Icons.fitness_center,
                      Muscle.values,
                      draft.muscles,
                      (muscle) => muscle.labels.localized(code),
                      extra: SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.filtersPrimary),
                        value: draft.primaryOnly,
                        onChanged: (value) =>
                            setState(() => draft.primaryOnly = value),
                      ),
                    ),
                    _group<Equipment?>(
                      l.filtersEquipment,
                      Icons.sports_gymnastics,
                      [null, ...Equipment.values],
                      draft.equipment,
                      (item) => item?.labels.localized(code) ?? l.bodyweight,
                    ),
                    _group(
                      l.filtersGoal,
                      Icons.flag_outlined,
                      ExerciseGoal.values,
                      draft.goals,
                      (goal) => goal.labels.localized(code),
                    ),
                    _group(
                      l.filtersCategory,
                      Icons.category_outlined,
                      ExerciseCategory.values,
                      draft.categories,
                      (category) => category.labels.localized(code),
                    ),
                    _group(
                      l.filtersLevel,
                      Icons.signal_cellular_alt,
                      Difficulty.values,
                      draft.difficulty,
                      (level) => level.labels.localized(code),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, draft),
                  child: Text(
                    l.filtersShow(count),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _group<T>(
    String title,
    IconData icon,
    List<T> options,
    Set<T> selected,
    String Function(T) label, {
    Widget? extra,
  }) {
    return ExpansionTile(
      key: PageStorageKey(title),
      leading: Icon(icon),
      title: Text(title),
      subtitle: selected.isEmpty
          ? null
          : Text(
              selected.map(label).join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      children: [
        ?extra,
        _Options<T>(
          options: options,
          label: label,
          selected: selected,
          onToggle: (item) => setState(() {
            if (!selected.remove(item)) selected.add(item);
          }),
        ),
      ],
    );
  }
}

class _Options<T> extends StatefulWidget {
  const _Options({
    required this.options,
    required this.label,
    required this.selected,
    required this.onToggle,
  });
  final List<T> options;
  final String Function(T) label;
  final Set<T> selected;
  final ValueChanged<T> onToggle;

  @override
  State<_Options<T>> createState() => _OptionsState<T>();
}

class _OptionsState<T> extends State<_Options<T>> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final searchable = widget.options.length > 12;
    final visible = widget.options
        .where(
          (item) =>
              query.isEmpty ||
              normalizeExerciseText(widget.label(item)).contains(query),
        )
        .toList();
    if (searchable) {
      visible.sort(
        (a, b) =>
            normalizeExerciseText(widget.label(a))
                .compareTo(normalizeExerciseText(widget.label(b))),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (searchable)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: TextField(
              key: const PageStorageKey('option-search'),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: context.l10n.filtersFind,
              ),
              onChanged: (value) =>
                  setState(() => query = normalizeExerciseText(value.trim())),
            ),
          ),
        if (visible.isEmpty) Text(context.l10n.filtersNone),
        Wrap(
          spacing: 8,
          children: [
            for (final item in visible)
              FilterChip(
                label: Text(widget.label(item), softWrap: true),
                selected: widget.selected.contains(item),
                onSelected: (_) => widget.onToggle(item),
              ),
          ],
        ),
      ],
    );
  }
}
