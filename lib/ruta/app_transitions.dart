import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Curvas y duraciones compartidas por las animaciones de navegación.
///
/// Mantenerlas en un solo lugar hace que las pantallas y las pestañas se
/// sientan parte del mismo sistema de movimiento.
class AppMotion {
  const AppMotion._();

  /// Entrada de una pantalla nueva con container transform.
  static const Duration enter = Duration(milliseconds: 440);

  /// Salida al volver a la pantalla anterior.
  static const Duration exit = Duration(milliseconds: 340);

  /// Cambio entre pestañas principales.
  static const Duration tab = Duration(milliseconds: 300);

  static const Curve containerCurve = Curves.easeInOutCubicEmphasized;
  static const Curve curve = Curves.easeOutCubic;
  static const Curve reverseCurve = Curves.easeInCubic;
}

/// Geometría y estilo del contenedor origen para una transición Container
/// Transform integrada con [GoRouter].
class ContainerTransformOrigin {
  const ContainerTransformOrigin({
    required this.rect,
    required this.borderRadius,
    required this.color,
    this.borderColor,
    this.borderWidth = 0,
  });

  final Rect rect;
  final BorderRadius borderRadius;
  final Color color;
  final Color? borderColor;
  final double borderWidth;

  /// Mide el rectángulo actual del widget asociado a [context] en las
  /// coordenadas del overlay raíz. Devuelve `null` si aún no tiene tamaño.
  static ContainerTransformOrigin? fromContext(
    BuildContext context, {
    required BorderRadius borderRadius,
    required Color color,
    Color? borderColor,
    double borderWidth = 0,
  }) {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.hasSize ||
        renderObject.size.isEmpty) {
      return null;
    }

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final ancestor = overlay?.context.findRenderObject();
    final offset = renderObject.localToGlobal(Offset.zero, ancestor: ancestor);

    return ContainerTransformOrigin(
      rect: offset & renderObject.size,
      borderRadius: borderRadius,
      color: color,
      borderColor: borderColor,
      borderWidth: borderWidth,
    );
  }
}

class _PendingOrigin {
  const _PendingOrigin({required this.path, required this.origin});

  final String path;
  final ContainerTransformOrigin origin;
}

_PendingOrigin? _pendingOrigin;
final Map<LocalKey, ContainerTransformOrigin> _routeOrigins = {};

ContainerTransformOrigin? _resolveOrigin(GoRouterState state) {
  final pending = _pendingOrigin;
  if (pending != null && pending.path == state.uri.path) {
    _pendingOrigin = null;
    if (_routeOrigins.length >= 16) {
      _routeOrigins.remove(_routeOrigins.keys.first);
    }
    _routeOrigins[state.pageKey] = pending.origin;
  }
  return _routeOrigins[state.pageKey];
}

/// Navega con [GoRouter.push] transformando el contenedor de [sourceContext]
/// hacia la pantalla destino.
Future<T?> pushContainerTransform<T extends Object?>(
  BuildContext sourceContext,
  String location, {
  Object? extra,
  BorderRadius borderRadius = const BorderRadius.all(Radius.circular(24)),
  Color? color,
  Color? borderColor,
  double borderWidth = 0,
}) {
  final origin = ContainerTransformOrigin.fromContext(
    sourceContext,
    borderRadius: borderRadius,
    color: color ?? Theme.of(sourceContext).colorScheme.surface,
    borderColor: borderColor,
    borderWidth: borderWidth,
  );
  return pushContainerTransformWithOrigin<T>(
    sourceContext,
    location,
    extra: extra,
    origin: origin,
  );
}

/// Variante de [pushContainerTransform] que recibe un [origin] medido
/// previamente (útil cuando la navegación ocurre tras cerrar un menú).
Future<T?> pushContainerTransformWithOrigin<T extends Object?>(
  BuildContext context,
  String location, {
  Object? extra,
  ContainerTransformOrigin? origin,
}) {
  if (origin != null) {
    final pending = _PendingOrigin(
      path: Uri.parse(location).path,
      origin: origin,
    );
    _pendingOrigin = pending;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (identical(_pendingOrigin, pending)) {
        _pendingOrigin = null;
      }
    });
  } else {
    _pendingOrigin = null;
  }
  return GoRouter.of(context).push<T>(location, extra: extra);
}

/// Página con transición Container Transform cuando existe un origen asociado
/// o una transición fluida equivalente (fade-through + escala) si se abre por
/// ruta directa.
Page<void> appTransitionPage(GoRouterState state, Widget child) {
  final origin = _resolveOrigin(state);

  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    opaque: origin == null,
    transitionDuration: AppMotion.enter,
    reverseTransitionDuration: AppMotion.exit,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        return child;
      }

      if (origin != null) {
        return _ContainerTransformTransition(
          origin: origin,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          child: child,
        );
      }

      return _FallbackPageTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        child: child,
      );
    },
  );
}

class _ContainerTransformTransition extends StatelessWidget {
  const _ContainerTransformTransition({
    required this.origin,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final ContainerTransformOrigin origin;
  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final targetSurface = Theme.of(context).scaffoldBackgroundColor;

    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondaryAnimation]),
      child: child,
      builder: (context, builtChild) {
        final content = builtChild!;
        final isSettled =
            animation.status == AnimationStatus.completed &&
            secondaryAnimation.isDismissed;
        if (isSettled) return content;

        final secondaryT = AppMotion.curve.transform(secondaryAnimation.value);
        final backgroundScale = lerpDouble(1.0, 0.96, secondaryT)!;

        if (animation.status == AnimationStatus.completed) {
          return Transform.scale(scale: backgroundScale, child: content);
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final fullSize = constraints.biggest;
            if (fullSize.isEmpty) return content;

            final fullRect = Offset.zero & fullSize;
            final t = AppMotion.containerCurve
                .transform(animation.value)
                .clamp(0.0, 1.0);

            final rect =
                MaterialRectArcTween(
                  begin: origin.rect,
                  end: fullRect,
                ).transform(t) ??
                fullRect;

            final radius =
                BorderRadius.lerp(origin.borderRadius, BorderRadius.zero, t) ??
                BorderRadius.zero;

            final scrimAlpha = (0.32 * Curves.easeOut.transform(t)).clamp(
              0.0,
              0.32,
            );

            final colorT = const Interval(
              0.0,
              0.45,
              curve: Curves.easeOut,
            ).transform(t);
            final fillColor =
                Color.lerp(origin.color, targetSurface, colorT) ??
                targetSurface;

            final borderAlpha = (1.0 - const Interval(0.0, 0.35).transform(t))
                .clamp(0.0, 1.0);
            final borderWidth = origin.borderWidth * borderAlpha;

            final contentOpacity = const Interval(
              0.18,
              0.72,
              curve: Curves.easeOut,
            ).transform(t);

            final shadowAlpha = (0.18 * (1.0 - (t - 0.5).abs() * 2)).clamp(
              0.0,
              0.18,
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                if (scrimAlpha > 0)
                  IgnorePointer(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: scrimAlpha),
                    ),
                  ),
                Positioned.fromRect(
                  rect: rect,
                  child: Transform.scale(
                    scale: backgroundScale,
                    child: Container(
                      decoration: BoxDecoration(
                        color: fillColor,
                        borderRadius: radius,
                        boxShadow: shadowAlpha > 0
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: shadowAlpha,
                                  ),
                                  blurRadius: 24,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 8),
                                ),
                              ]
                            : null,
                      ),
                      foregroundDecoration:
                          borderWidth > 0.05 && origin.borderColor != null
                          ? BoxDecoration(
                              borderRadius: radius,
                              border: Border.all(
                                color: origin.borderColor!.withValues(
                                  alpha: borderAlpha,
                                ),
                                width: borderWidth,
                              ),
                            )
                          : null,
                      child: ClipRRect(
                        borderRadius: radius,
                        child: FittedBox(
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: fullSize.width,
                            height: fullSize.height,
                            child: IgnorePointer(
                              ignoring:
                                  animation.status != AnimationStatus.completed,
                              child: Opacity(
                                opacity: contentOpacity,
                                child: content,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _FallbackPageTransition extends StatelessWidget {
  const _FallbackPageTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: AppMotion.containerCurve,
    );
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppMotion.curve,
      reverseCurve: AppMotion.reverseCurve,
    );

    final opacity = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
    );
    final scale = Tween<double>(begin: 0.92, end: 1).animate(enter);
    final offset = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(enter);

    final backgroundScale = Tween<double>(begin: 1, end: 0.96).animate(exit);
    final backgroundOffset = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.012, 0),
    ).animate(exit);

    return FadeTransition(
      opacity: opacity,
      child: SlideTransition(
        position: offset,
        child: ScaleTransition(
          scale: scale,
          child: SlideTransition(
            position: backgroundOffset,
            child: ScaleTransition(scale: backgroundScale, child: child),
          ),
        ),
      ),
    );
  }
}

/// Contenedor animado para las pestañas principales.
///
/// Mantiene montadas todas las ramas (como [IndexedStack]) para no perder su
/// estado, pero cruza la rama activa con un fundido y una escala suaves en
/// lugar de cambiar de golpe.
class AnimatedBranchContainer extends StatelessWidget {
  const AnimatedBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final order = <int>[
      for (var index = 0; index < children.length; index++)
        if (index != currentIndex) index,
      if (currentIndex >= 0 && currentIndex < children.length) currentIndex,
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        for (final index in order)
          _BranchMotion(
            key: ValueKey(index),
            active: index == currentIndex,
            child: children[index],
          ),
      ],
    );
  }
}

class _BranchMotion extends StatelessWidget {
  const _BranchMotion({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return Offstage(
        offstage: !active,
        child: TickerMode(enabled: active, child: child),
      );
    }

    return IgnorePointer(
      ignoring: !active,
      child: ExcludeFocus(
        excluding: !active,
        child: ExcludeSemantics(
          excluding: !active,
          child: AnimatedOpacity(
            opacity: active ? 1 : 0,
            duration: AppMotion.tab,
            curve: AppMotion.curve,
            child: AnimatedScale(
              scale: active ? 1 : 0.96,
              duration: AppMotion.tab,
              curve: AppMotion.curve,
              child: AnimatedSlide(
                offset: active ? Offset.zero : const Offset(0, 0.015),
                duration: AppMotion.tab,
                curve: AppMotion.curve,
                child: TickerMode(enabled: active, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
