import 'package:flutter/material.dart';

import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';

class QuoinLinkPill extends StatelessWidget {
  const QuoinLinkPill({
    super.key,
    required this.label,
    required this.onTap,
    this.value,
    this.sign = 0,
    this.icon,
  });

  final String label;
  final String? value;
  final QuoinIconData? icon;
  final int sign;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final value = this.value;
    return Semantics(
      button: true,
      label: spoken(context, value == null ? label : '$label, $value'),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Center(
            widthFactor: 1,
            child: Material(
              animationDuration: Duration.zero,
              color: Colors.transparent,
              shape: StadiumBorder(side: BorderSide(color: c.border)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: QuoinSpace.xs,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: QuoinSpace.s,
                      children: [
                        if (icon case final icon?)
                          QuoinIcon(
                            icon,
                            size: QuoinIconSize.small,
                            color: c.body,
                          ),
                        Flexible(
                          child: Text(
                            label,
                            style: type.secondary.copyWith(color: c.body),
                          ),
                        ),
                        if (value != null)
                          Text(
                            value,
                            style: type.secondary.mono.copyWith(
                              color: switch (sign) {
                                > 0 => c.positive,
                                < 0 => c.negative,
                                _ => c.muted,
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
