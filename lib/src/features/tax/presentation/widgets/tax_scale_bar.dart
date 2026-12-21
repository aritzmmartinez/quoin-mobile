import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';

class TaxScaleBar extends StatelessWidget {
  const TaxScaleBar({super.key, required this.scale, required this.base});

  final SavingsBaseTaxScale scale;
  final Dec base;

  @override
  Widget build(BuildContext context) {
    final format = QuoinFormat.of(context);
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final at = base.toDouble();
    final brackets = scale.brackets;
    final spans = <({double from, double to, Dec rate})>[];
    for (final (i, b) in brackets.indexed) {
      final from = Dec.parse(b.from).toDouble();
      final previous = i == 0
          ? from
          : from - Dec.parse(brackets[i - 1].from).toDouble();
      final to = switch (b.to) {
        final to? => Dec.parse(to).toDouble(),
        null => from + math.max(previous, at - from),
      };
      spans.add((from: from, to: to, rate: Dec.parse(b.rate)));
    }

    return Semantics(
      container: true,
      label: [
        for (final s in brackets)
          '${format.plain.money(Money.parse(s.from), decimals: 0)} '
              '${format.rate(Dec.parse(s.rate))}',
      ].join(', '),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: QuoinSpace.xs,
        children: [
          for (final (i, s) in spans.indexed)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: QuoinSpace.tight,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(QuoinSpace.xs),
                    child: SizedBox(
                      height: QuoinSpace.row,
                      child: LinearProgressIndicator(
                        value: ((at - s.from) / (s.to - s.from)).clamp(0, 1),
                        backgroundColor: c.borderSubtle,
                        color: c.accent,
                      ),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    // As wide as the widest label, so all shrink alike.
                    child: IndexedStack(
                      index: i,
                      children: [
                        for (final label in spans)
                          Text(
                            format.rate(label.rate),
                            maxLines: 1,
                            style: type.small.mono.copyWith(color: c.muted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
