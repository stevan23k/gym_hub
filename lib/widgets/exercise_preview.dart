import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/exercise.dart';
import 'package:gym_hub/models/exercise_enums.dart';
import 'package:gym_hub/models/exercise_summary.dart';
import 'package:gym_hub/services/exercise_service.dart';
import 'package:gym_hub/widgets/custom_button.dart';

/// Primera imagen disponible del ejercicio.
String? exerciseImageAsset(Exercise exercise) {
  return exercise.images.startAsset ??
      exercise.images.peakAsset ??
      exercise.images.mainAsset;
}

/// Miniatura cuadrada con un fallback cuando el ejercicio no tiene imagen.
class ExerciseThumbnail extends StatelessWidget {
  const ExerciseThumbnail({
    super.key,
    required this.imageAsset,
    this.size = 58,
    this.borderRadius = 16,
  });

  final String? imageAsset;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: imageAsset == null
          ? _placeholder(context)
          : Image.asset(
              imageAsset!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: (size * 3).round(),
              errorBuilder: (_, _, _) => _placeholder(context),
            ),
    );
  }

  Widget _placeholder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: size,
      height: size,
      color: scheme.primary.withValues(alpha: 0.06),
      child: Icon(
        LucideIcons.dumbbell,
        size: size * 0.42,
        color: scheme.secondary,
      ),
    );
  }
}

/// Fila de ejercicio con miniatura, datos básicos y botón de vista previa.
class ExerciseListTile extends StatelessWidget {
  const ExerciseListTile({
    super.key,
    required this.exercise,
    required this.onTap,
    this.onPreview,
  });

  final ExerciseSummary exercise;
  final VoidCallback onTap;
  final VoidCallback? onPreview;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final equipment =
        exercise.equipment?.labels.localized(context.l10n.localeName) ??
        context.l10n.bodyweight;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: scheme.secondary.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                ExerciseThumbnail(imageAsset: exercise.imageAsset),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.nameFor(context.l10n.localeName),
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
                        '${exercise.bodyPart.labels.localized(context.l10n.localeName)} · $equipment',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        exercise.difficulty.labels.localized(
                          context.l10n.localeName,
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onPreview != null)
                  IconButton(
                    onPressed: onPreview,
                    tooltip: context.l10n.previewTooltip,
                    icon: Icon(LucideIcons.eye, color: scheme.primary),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(
                      LucideIcons.chevron_right,
                      color: scheme.secondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Abre una vista previa del ejercicio. Devuelve `true` si el usuario eligió
/// usarlo (solo cuando [allowSelect] es true).
Future<bool?> showExercisePreview(
  BuildContext context,
  Exercise exercise, {
  bool allowSelect = true,
  String? actionLabel,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => ExercisePreviewSheet(
      exercise: exercise,
      allowSelect: allowSelect,
      actionLabel: actionLabel,
    ),
  );
}

/// Igual que [showExercisePreview], pero recibe un resumen y carga el detalle
/// completo recién al abrir la hoja.
Future<bool?> showExercisePreviewSummary(
  BuildContext context,
  ExerciseSummary summary, {
  bool allowSelect = true,
  String? actionLabel,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _ExercisePreviewLoader(
      summary: summary,
      allowSelect: allowSelect,
      actionLabel: actionLabel,
    ),
  );
}

class _ExercisePreviewLoader extends StatefulWidget {
  const _ExercisePreviewLoader({
    required this.summary,
    required this.allowSelect,
    required this.actionLabel,
  });

  final ExerciseSummary summary;
  final bool allowSelect;
  final String? actionLabel;

  @override
  State<_ExercisePreviewLoader> createState() => _ExercisePreviewLoaderState();
}

class _ExercisePreviewLoaderState extends State<_ExercisePreviewLoader> {
  late final Future<Exercise> _detalle = ExerciseService.details(
    widget.summary,
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return FutureBuilder<Exercise>(
      future: _detalle,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 42, color: scheme.error),
                  const SizedBox(height: 12),
                  Text(
                    context.l10n.previewLoadError,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: scheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.l10n.close),
                  ),
                ],
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return SafeArea(
            top: false,
            child: SizedBox(
              height: 260,
              child: Center(
                child: CircularProgressIndicator(color: scheme.primary),
              ),
            ),
          );
        }

        return ExercisePreviewSheet(
          exercise: snapshot.data!,
          allowSelect: widget.allowSelect,
          actionLabel: widget.actionLabel,
        );
      },
    );
  }
}

class ExercisePreviewSheet extends StatelessWidget {
  const ExercisePreviewSheet({
    super.key,
    required this.exercise,
    this.allowSelect = true,
    this.actionLabel,
  });

  final Exercise exercise;
  final bool allowSelect;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muscles = [...exercise.primaryMuscles, ...exercise.secondaryMuscles];
    final instructions = exercise.instructionsFor(context.l10n.localeName);
    final tips = exercise.tipsFor(context.l10n.localeName);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.secondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ExercisePositions(
                      key: ValueKey(exercise.id),
                      exercise: exercise,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      exercise.nameFor(context.l10n.localeName),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: scheme.primary,
                      ),
                    ),
                    if (exercise.nameEn !=
                        exercise.nameFor(context.l10n.localeName)) ...[
                      const SizedBox(height: 2),
                      Text(
                        exercise.nameEn,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MetaChip(
                          icon: LucideIcons.target,
                          label: exercise.bodyPart.labels.localized(
                            context.l10n.localeName,
                          ),
                        ),
                        _MetaChip(
                          icon: LucideIcons.gauge,
                          label: exercise.difficulty.labels.localized(
                            context.l10n.localeName,
                          ),
                        ),
                        _MetaChip(
                          icon: LucideIcons.dumbbell,
                          label:
                              exercise.equipment?.labels.localized(
                                context.l10n.localeName,
                              ) ??
                              context.l10n.bodyweight,
                        ),
                        _MetaChip(
                          icon: LucideIcons.layers,
                          label: exercise.category.labels.localized(
                            context.l10n.localeName,
                          ),
                        ),
                      ],
                    ),
                    if (exercise
                        .descriptionFor(context.l10n.localeName)
                        .trim()
                        .isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        exercise.descriptionFor(context.l10n.localeName),
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                    if (muscles.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      _SectionTitle(context.l10n.previewMuscles),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final muscle in muscles)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                muscle.labels.localized(
                                  context.l10n.localeName,
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (instructions.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      _SectionTitle(context.l10n.previewHowTo),
                      const SizedBox(height: 10),
                      for (var i = 0; i < instructions.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  instructions[i],
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.35,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (tips.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _SectionTitle(context.l10n.previewTips),
                      const SizedBox(height: 10),
                      for (final tip in tips)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                LucideIcons.lightbulb,
                                size: 18,
                                color: scheme.secondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  tip,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            if (allowSelect)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                child: CustomButton(
                  text: actionLabel ?? context.l10n.previewAction,
                  onPressed: () => Navigator.pop(context, true),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: scheme.primary,
      ),
    );
  }
}

class _ExercisePositions extends StatefulWidget {
  const _ExercisePositions({super.key, required this.exercise});
  final Exercise exercise;

  @override
  State<_ExercisePositions> createState() => _ExercisePositionsState();
}

class _ExercisePositionsState extends State<_ExercisePositions> {
  bool _end = false;

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    final images = exercise.images;
    final paired = images.startAsset != null && images.peakAsset != null;
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final name = exercise.nameFor(l.localeName);
    final placeholder = Icon(
      LucideIcons.dumbbell,
      size: 64,
      color: scheme.secondary,
    );
    Widget frame(String? asset, String description) => asset == null
        ? placeholder
        : Image.asset(
            asset,
            fit: BoxFit.contain,
            semanticLabel: description,
            errorBuilder: (_, _, _) => placeholder,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: ColoredBox(
            color: scheme.surfaceContainerLow,
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: paired
                  ? IndexedStack(
                      index: _end ? 1 : 0,
                      sizing: StackFit.expand,
                      children: [
                        frame(images.startAsset, '$name · ${l.previewStart}'),
                        frame(images.peakAsset, '$name · ${l.previewEnd}'),
                      ],
                    )
                  : frame(exerciseImageAsset(exercise), name),
            ),
          ),
        ),
        if (paired) ...[
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l.previewStart)),
              ButtonSegment(value: true, label: Text(l.previewEnd)),
            ],
            selected: {_end},
            onSelectionChanged: (selection) =>
                setState(() => _end = selection.single),
          ),
        ],
      ],
    );
  }
}
