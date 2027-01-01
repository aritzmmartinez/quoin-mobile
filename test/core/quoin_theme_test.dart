import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  for (final (name, theme) in [
    ('dark', quoinDarkTheme),
    ('light', quoinLightTheme),
  ]) {
    final c = theme.extension<QuoinColors>()!;
    Color thumb(Set<WidgetState> states) =>
        theme.switchTheme.thumbColor!.resolve(states)!;
    Color outline(Set<WidgetState> states) =>
        theme.switchTheme.trackOutlineColor!.resolve(states)!;
    const off = <WidgetState>{};
    const disabled = {WidgetState.disabled};

    test('$name: a switch that is off reaches 3:1', () {
      final track = theme.colorScheme.surfaceContainerHighest;
      expect(_contrast(thumb(off), track), greaterThanOrEqualTo(3));
      for (final behind in [track, c.surface, c.bg]) {
        expect(_contrast(outline(off), behind), greaterThanOrEqualTo(3));
      }
    });

    test('$name: a disabled switch is clearly fainter than one that is '
        'off', () {
      expect(_contrast(thumb(off), thumb(disabled)), greaterThanOrEqualTo(2));
      expect(
        _contrast(outline(off), outline(disabled)),
        greaterThanOrEqualTo(2),
      );
    });
  }
}
