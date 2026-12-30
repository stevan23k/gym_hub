import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_hub/l10n/localization.dart';
import 'package:gym_hub/ruta/app_tabs.dart';

/// Barra de navegación flotante (tipo dock).
///
/// Las pestañas inactivas muestran solo su icono y la activa se expande en una
/// cápsula con su nombre. La isla aparece una vez al abrir la app y se mantiene
/// centrada con un pequeño margen respecto de los bordes de la pantalla.
class NavBar extends StatefulWidget {
  const NavBar({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  State<NavBar> createState() => _NavBarState();
}

class _NavBarState extends State<NavBar> with SingleTickerProviderStateMixin {
  static const Duration _enterDuration = Duration(milliseconds: 520);
  static const Duration _itemDuration = Duration(milliseconds: 360);
  static const Curve _enterCurve = Cubic(0.22, 1, 0.36, 1);

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: _enterDuration,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0, 0.8, curve: Curves.easeOut),
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.5),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _entrance, curve: _enterCurve));

  bool _motionConfigured = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motionConfigured) return;
    _motionConfigured = true;

    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  void _select(int index) {
    HapticFeedback.selectionClick();
    widget.onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final dock = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.16),
            blurRadius: 30,
            spreadRadius: -4,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.08),
            blurRadius: 24,
            spreadRadius: -8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.surface.withValues(alpha: 0.55),
                  scheme.surface.withValues(alpha: 0.3),
                ],
              ),
              borderRadius: BorderRadius.circular(36),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < AppTab.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  _DockItem(
                    tab: AppTab.values[i],
                    selected: i == widget.currentIndex,
                    reduceMotion: reduceMotion,
                    onTap: () => _select(i),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: FadeTransition(
                  opacity: reduceMotion ? kAlwaysCompleteAnimation : _fade,
                  child: SlideTransition(
                    position: reduceMotion
                        ? const AlwaysStoppedAnimation<Offset>(Offset.zero)
                        : _slide,
                    child: dock,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockItem extends StatefulWidget {
  const _DockItem({
    required this.tab,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  State<_DockItem> createState() => _DockItemState();
}

class _DockItemState extends State<_DockItem> {
  static const Curve _uiCurve = Cubic(0.2, 0.8, 0.2, 1);

  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  Duration get _itemDuration =>
      widget.reduceMotion ? Duration.zero : _NavBarState._itemDuration;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selected = widget.selected;

    // El color se interpola junto con el fondo para que el cambio de pestaña
    // no se sienta como un salto.
    final iconColor = selected
        ? scheme.onPrimary
        : (_hovered || _focused)
        ? scheme.primary
        : scheme.onSurfaceVariant;

    final highlight = selected || _hovered || _focused;

    return Semantics(
      button: true,
      selected: selected,
      label: widget.tab.label(context.l10n),
      excludeSemantics: true,
      child: Tooltip(
        message: widget.tab.label(context.l10n),
        excludeFromSemantics: true,
        waitDuration: const Duration(milliseconds: 450),
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          onShowHoverHighlight: (value) => setState(() => _hovered = value),
          onShowFocusHighlight: (value) => setState(() => _focused = value),
          shortcuts: const <ShortcutActivator, Intent>{
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          },
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: (_) => setState(() => _pressed = false),
            onTap: widget.onTap,
            child: AnimatedScale(
              scale: _pressed && !widget.reduceMotion ? 0.96 : 1,
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              child: AnimatedContainer(
                duration: _itemDuration,
                curve: _uiCurve,
                height: 52,
                padding: EdgeInsets.symmetric(horizontal: selected ? 16 : 0),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      selected
                          ? scheme.primary
                          : highlight
                          ? scheme.primary.withValues(alpha: 0.12)
                          : Colors.transparent,
                      selected
                          ? scheme.secondary
                          : highlight
                          ? scheme.secondary.withValues(alpha: 0.12)
                          : Colors.transparent,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    width: 2,
                    color: _focused
                        ? (selected ? scheme.onPrimary : scheme.primary)
                        : Colors.transparent,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(
                        alpha: selected ? 0.35 : 0,
                      ),
                      blurRadius: selected ? 18 : 0,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 52,
                      height: 52,
                      child: Center(
                        child: AnimatedScale(
                          scale: selected ? 1.08 : 1,
                          duration: _itemDuration,
                          curve: _uiCurve,
                          child: TweenAnimationBuilder<Color?>(
                            tween: ColorTween(end: iconColor),
                            duration: _itemDuration,
                            curve: _uiCurve,
                            builder: (context, color, _) =>
                                Icon(widget.tab.icon, size: 22, color: color),
                          ),
                        ),
                      ),
                    ),
                    ClipRect(
                      child: AnimatedAlign(
                        alignment: Alignment.centerLeft,
                        widthFactor: selected ? 1 : 0,
                        duration: _itemDuration,
                        curve: _uiCurve,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8, right: 2),
                          child: Text(
                            widget.tab.label(context.l10n),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.fade,
                            style: TextStyle(
                              color: scheme.onPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.1,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
