import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';

class AllocationSegment {
  const AllocationSegment({
    required this.label,
    required this.fraction,
    required this.percent,
    this.unclassified = false,
  });

  final String label;
  final double fraction;
  final String percent;
  final bool unclassified;
}

class AllocationBar extends StatelessWidget {
  const AllocationBar({super.key, required this.segments});

  static const double height = 64;

  final List<AllocationSegment> segments;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final ramp = [c.dn1, c.dn2, c.dn3, c.dn4, c.dn5];
    var rank = 0;
    final fills = [
      for (final s in segments)
        s.unclassified ? null : ramp[(rank++).clamp(0, ramp.length - 1)],
    ];
    BoxDecoration paint(int i, BorderRadius radius) => BoxDecoration(
      color: fills[i] ?? c.borderSubtle,
      border: fills[i] == null ? Border.all(color: c.border) : null,
      borderRadius: radius,
    );

    return Semantics(
      container: true,
      label: [for (final s in segments) '${s.label} ${s.percent}'].join(', '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: QuoinSpace.card,
        children: [
          SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: QuoinSpace.xs,
              children: [
                for (final (i, s) in segments.indexed)
                  Expanded(
                    flex: math.max(1, (s.fraction * 1000).round()),
                    child: DecoratedBox(
                      decoration: paint(
                        i,
                        BorderRadius.circular(QuoinRadius.tile),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (final (i, s) in segments.indexed)
            Row(
              spacing: QuoinSpace.row,
              children: [
                DecoratedBox(
                  decoration: paint(i, BorderRadius.circular(QuoinSpace.row)),
                  child: const SizedBox.square(dimension: QuoinSpace.row),
                ),
                Expanded(
                  child: Text(
                    s.label,
                    style: type.row.copyWith(
                      color: c.body,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                Text(s.percent, style: type.row.mono.copyWith(color: c.text)),
              ],
            ),
        ],
      ),
    );
  }
}
