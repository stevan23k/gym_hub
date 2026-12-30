import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/models/day_progress.dart';
import 'package:gym_hub/ruta/app_transitions.dart';

enum DayCardVariant { normal, selected, today }

class WeekDays extends StatefulWidget {
  const WeekDays({super.key, required this.days, this.onDayTap});

  final List<String> days;
  final void Function(int index)? onDayTap;

  @override
  State<WeekDays> createState() => _WeekDaysState();
}

class _WeekDaysState extends State<WeekDays> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(widget.days.length, (index) {
        return DayCard(
          day: widget.days[index],
          variant: _selected == index
              ? DayCardVariant.selected
              : DayCardVariant.normal,
          onTap: () {
            setState(() => _selected = index);
            widget.onDayTap?.call(index);
          },
        );
      }),
    );
  }
}

class DayCard extends StatefulWidget {
  const DayCard({
    super.key,
    required this.day,
    this.variant = DayCardVariant.normal,
    this.isRestDay = false,
    this.progress,
    this.onTap,
    this.onContainerTap,
  });

  final String day;
  final DayCardVariant variant;
  final bool isRestDay;
  final DayProgress? progress;
  final VoidCallback? onTap;
  final void Function(ContainerTransformOrigin? origin)? onContainerTap;

  @override
  State<DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<DayCard> {
  final GlobalKey _cardKey = GlobalKey();
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isNormal = widget.variant == DayCardVariant.normal;
    final isToday = widget.variant == DayCardVariant.today;

    final Color color;
    final Color borderColor;
    final Color labelColor;

    if (widget.isRestDay) {
      color = isNormal ? scheme.tertiary : scheme.tertiaryContainer;
      borderColor = isNormal ? scheme.onTertiary : scheme.tertiary;
      labelColor = isNormal ? scheme.onTertiary : scheme.onTertiaryContainer;
    } else {
      color = switch (widget.variant) {
        DayCardVariant.normal => scheme.surface,
        DayCardVariant.selected => scheme.primary,
        DayCardVariant.today => scheme.secondaryContainer,
      };
      borderColor = switch (widget.variant) {
        DayCardVariant.normal => scheme.primary,
        DayCardVariant.selected => scheme.onPrimary,
        DayCardVariant.today => scheme.onSecondaryContainer,
      };
      labelColor = switch (widget.variant) {
        DayCardVariant.normal => scheme.primary,
        DayCardVariant.selected => scheme.onPrimary,
        DayCardVariant.today => scheme.onSecondaryContainer,
      };
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 20),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onContainerTap != null
            ? () {
                final cardContext = _cardKey.currentContext;
                final origin = cardContext == null
                    ? null
                    : ContainerTransformOrigin.fromContext(
                        cardContext,
                        borderRadius: BorderRadius.circular(50),
                        color: color,
                        borderColor: borderColor,
                        borderWidth: 4,
                      );
                widget.onContainerTap!(origin);
              }
            : widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            key: _cardKey,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: isNormal ? 350 : 380,
            height: 95,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: borderColor, width: 4),
            ),
            child: Padding(
              padding: const EdgeInsets.only(left: 20, right: 14),
              child: Row(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.day(widget.day),
                        style: TextStyle(
                          fontSize: 30,
                          color: labelColor,
                          fontWeight: FontWeight.bold,
                          height: 1.1,
                        ),
                      ),
                      if (widget.isRestDay)
                        Text(
                          isToday
                              ? context.l10n.dayCardRestToday
                              : context.l10n.dayCardRest,
                          style: TextStyle(
                            fontSize: 13,
                            color: labelColor.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  if (widget.isRestDay)
                    _RestBadge(
                      color: labelColor,
                      trackColor: labelColor.withValues(alpha: 0.25),
                    )
                  else
                    _ProgressRing(
                      value: widget.progress?.percentage ?? 0,
                      percent: widget.progress?.percent ?? 0,
                      color: labelColor,
                      trackColor: labelColor.withValues(alpha: 0.25),
                      labelColor: labelColor,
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

/// Insignia circular para los días asignados como descanso.
class _RestBadge extends StatelessWidget {
  const _RestBadge({required this.color, required this.trackColor});

  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: trackColor,
        border: Border.all(color: color.withValues(alpha: 0.45), width: 2),
      ),
      child: Icon(LucideIcons.moon, size: 28, color: color),
    );
  }
}

/// Gráfica circular con el porcentaje completado del día.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.value,
    required this.percent,
    required this.color,
    required this.trackColor,
    required this.labelColor,
  });

  final double value;
  final int percent;
  final Color color;
  final Color trackColor;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      height: 62,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: value.clamp(0.0, 1.0),
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              backgroundColor: trackColor,
              color: color,
            ),
          ),
          Text(
            '$percent%',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: labelColor,
            ),
          ),
        ],
      ),
    );
  }
}
