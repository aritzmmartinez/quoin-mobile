import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';

class QuoinChip extends StatelessWidget {
  const QuoinChip.code({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  }) : mono = true;

  const QuoinChip.text({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  }) : mono = false;

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool mono;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        animationDuration: Duration.zero,
        color: selected ? c.accent : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.accent : c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: QuoinSpace.tight,
            ),
            child: Center(
              widthFactor: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: QuoinSpace.s,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style:
                          (mono
                                  ? QuoinType.of(context).control.mono
                                  : QuoinType.of(context).control)
                              .copyWith(color: selected ? c.onAccent : c.body),
                    ),
                  ),
                  if (count case final count?)
                    Text(
                      '$count',
                      style: QuoinType.of(context).small.mono
                          .copyWith(color: selected ? c.onAccent : c.muted),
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
