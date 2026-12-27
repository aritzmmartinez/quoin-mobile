import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';

enum QuoinBarStyle { blur, plain }

/// One capture of what lies behind the bar, shared by every [QuoinBarSurface]
/// inside it: the pill and a detached button cost one blur, not two. With
/// [QuoinBarStyle.plain] nothing is captured: each surface is an opaque shape
/// in the tint's colour.
///
/// The blur is the engine's own, never a fragment shader: a glass shader kept
/// a mid-range GPU at its limit while scrolling and compiled for two seconds
/// at every start.
class QuoinBarLayer extends StatelessWidget {
  const QuoinBarLayer({
    super.key,
    this.style = QuoinBarStyle.blur,
    required this.child,
  });

  final QuoinBarStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scoped = _BarStyleScope(style: style, child: child);
    return switch (style) {
      QuoinBarStyle.blur => BackdropGroup(child: scoped),
      QuoinBarStyle.plain => scoped,
    };
  }
}

class _BarStyleScope extends InheritedWidget {
  const _BarStyleScope({required this.style, required super.child});

  final QuoinBarStyle style;

  static QuoinBarStyle of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BarStyleScope>()?.style ??
      QuoinBarStyle.plain;

  @override
  bool updateShouldNotify(_BarStyleScope old) => old.style != style;
}

/// A shape of the bar, drawn in the nearest [QuoinBarLayer]: the pill, or a
/// [QuoinBarSurface.circle] as wide as the pill is high.
class QuoinBarSurface extends StatelessWidget {
  const QuoinBarSurface({super.key, required this.child}) : _circle = false;

  const QuoinBarSurface.circle({super.key, required this.child})
    : _circle = true;

  static const double height = 68;

  /// How much of the tint covers the backdrop: enough to keep the labels
  /// legible over any row, little enough that what scrolls under shows. Light
  /// needs more: the darkest slice of the allocation passes under it.
  static const darkTintOpacity = 0.55;
  static const lightTintOpacity = 0.70;

  static const _shape = RoundedSuperellipseBorder(
    borderRadius: BorderRadius.all(Radius.circular(height / 2)),
  );

  static final _blur = ImageFilter.blur(
    sigmaX: 14,
    sigmaY: 14,
    tileMode: TileMode.mirror,
  );

  final Widget child;
  final bool _circle;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = dark ? c.border : c.surface;
    final content = SizedBox(
      height: height,
      width: _circle ? height : null,
      child: child,
    );
    final surface = switch (_BarStyleScope.of(context)) {
      QuoinBarStyle.blur => ClipRSuperellipse(
        borderRadius: BorderRadius.circular(height / 2),
        child: BackdropFilter.grouped(
          filter: _blur,
          child: ColoredBox(
            color: tint.withValues(
              alpha: dark ? darkTintOpacity : lightTintOpacity,
            ),
            child: content,
          ),
        ),
      ),
      // Opaque: with no blur under it, rows showing through would fight the
      // labels.
      QuoinBarStyle.plain => DecoratedBox(
        decoration: ShapeDecoration(color: tint, shape: _shape),
        child: content,
      ),
    };
    return CustomPaint(foregroundPainter: _TopRim(c.rim), child: surface);
  }
}

class _TopRim extends CustomPainter {
  const _TopRim(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final path = QuoinBarSurface._shape.getOuterPath(rect);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0, 0.5],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_TopRim old) => old.color != color;
}
