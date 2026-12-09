import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';

class GroupHeader extends StatelessWidget {
  const GroupHeader({super.key, required this.label, this.total, this.action});

  final String label;
  final String? total;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    final style = QuoinType.of(context).secondary
        .copyWith(color: c.body, fontWeight: FontWeight.w500);
    final total = this.total;
    final heading = Semantics(
      header: true,
      label: total == null ? label : spoken(context, '$label, $total'),
      excludeSemantics: true,
      child: Flex(
        direction: QuoinType.largeText(context)
            ? Axis.vertical
            : Axis.horizontal,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: QuoinSpace.s,
        children: [
          if (QuoinType.largeText(context))
            Text(label, style: style)
          else
            Expanded(child: Text(label, style: style)),
          if (total != null)
            Text(
              total,
              style: style.mono.copyWith(
                color: c.muted,
                fontWeight: FontWeight.w400,
              ),
            ),
        ],
      ),
    );
    final action = this.action;
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: QuoinSpace.s),
      child: switch (action) {
        null => heading,
        _ when QuoinType.largeText(context) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [heading, action],
        ),
        _ => Row(
          spacing: QuoinSpace.s,
          children: [
            Expanded(child: heading),
            action,
          ],
        ),
      },
    );
  }
}
