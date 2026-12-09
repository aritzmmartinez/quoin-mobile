import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';

typedef Stat = ({String label, String value, int sign});

class StatColumns extends StatelessWidget {
  const StatColumns({super.key, required this.stats}) : _figures = false;

  const StatColumns.figures({super.key, required this.stats}) : _figures = true;

  final List<Stat> stats;
  final bool _figures;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    Widget label(Stat stat) =>
        Text(stat.label, style: type.small.copyWith(color: c.muted));
    Widget figure(Stat stat, TextStyle role) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        stat.value,
        maxLines: 1,
        style: role.mono.copyWith(
          color: switch (stat.sign) {
            > 0 => c.positive,
            < 0 => c.negative,
            _ => c.text,
          },
        ),
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: QuoinSpace.m,
      children: [
        for (final stat in stats)
          Expanded(
            child: Semantics(
              container: true,
              label: spoken(context, '${stat.label}, ${stat.value}'),
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: _figures ? QuoinSpace.xxs : QuoinSpace.xs,
                children: _figures
                    ? [figure(stat, type.title), label(stat)]
                    : [
                        label(stat),
                        figure(
                          stat,
                          type.row.copyWith(fontWeight: FontWeight.w400),
                        ),
                      ],
              ),
            ),
          ),
      ],
    );
  }
}
