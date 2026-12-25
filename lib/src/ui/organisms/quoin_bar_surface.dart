import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';

enum QuoinBarStyle { glass, plain }

abstract final class QuoinGlass {
  static Future<void> initialize() => LiquidGlassWidgets.initialize();

  static Widget wrap({required bool enabled, required Widget child}) => enabled
      ? LiquidGlassWidgets.wrap(
          brightnessResolver: Theme.maybeBrightnessOf,
          child: child,
        )
      : child;
}

/// One capture of what lies behind the bar, shared by every [QuoinBarSurface]
/// inside it: the pill and a detached button refract the same backdrop and
/// cost one pass, not two. With [QuoinBarStyle.plain] there is no capture:
/// each surface is an opaque shape in the glass's tint colour.
///
/// Premium quality: the standard shader keeps a hard rim over dark backdrops.
/// No blending, so shapes a few pixels apart stay apart instead of melting
/// into each other.
class QuoinGlassLayer extends StatelessWidget {
  const QuoinGlassLayer({
    super.key,
    this.style = QuoinBarStyle.glass,
    required this.child,
  });

  /// How much of the tint covers the backdrop: enough to keep the labels
  /// legible over any row, little enough that what scrolls under shows.
  static const tintOpacity = 0.55;

  final QuoinBarStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scoped = _BarStyleScope(style: style, child: child);
    if (style == QuoinBarStyle.plain) return scoped;
    final c = QuoinColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final settings = dark
        ? LiquidGlassSettings.ios27Dark
        : LiquidGlassSettings.ios27Light.copyWith(rimShade: 0);
    return AdaptiveLiquidGlassLayer(
      quality: GlassQuality.premium,
      blendAmount: 0,
      settings: settings.copyWith(
        glassColor: (dark ? c.border : c.surface).withValues(
          alpha: tintOpacity,
        ),
      ),
      child: scoped,
    );
  }
}

class _BarStyleScope extends InheritedWidget {
  const _BarStyleScope({required this.style, required super.child});

  final QuoinBarStyle style;

  static QuoinBarStyle of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BarStyleScope>()?.style ??
      QuoinBarStyle.glass;

  @override
  bool updateShouldNotify(_BarStyleScope old) => old.style != style;
}

/// A shape of the bar, drawn in the nearest [QuoinGlassLayer]: the pill, or a
/// [QuoinBarSurface.circle] as wide as the pill is high.
class QuoinBarSurface extends StatelessWidget {
  const QuoinBarSurface({super.key, required this.child}) : _circle = false;

  const QuoinBarSurface.circle({super.key, required this.child})
    : _circle = true;

  static const double height = 68;

  static const _shape = RoundedSuperellipseBorder(
    borderRadius: BorderRadius.all(Radius.circular(height / 2)),
  );

  final Widget child;
  final bool _circle;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    final width = _circle ? height : null;
    final surface = switch (_BarStyleScope.of(context)) {
      QuoinBarStyle.glass => GlassContainer(
        quality: GlassQuality.premium,
        height: height,
        width: width,
        shape: const LiquidRoundedSuperellipse(borderRadius: height / 2),
        child: child,
      ),
      // Opaque: with no blur under it, rows showing through would fight the
      // labels.
      QuoinBarStyle.plain => DecoratedBox(
        decoration: ShapeDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? c.border
              : c.surface,
          shape: _shape,
        ),
        child: SizedBox(height: height, width: width, child: child),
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
