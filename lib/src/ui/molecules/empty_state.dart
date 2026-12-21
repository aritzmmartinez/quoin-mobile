import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onSecondary,
    this.tertiaryLabel,
    this.onTertiary,
    this.negative = false,
  }) : assert((actionLabel == null) == (onAction == null));

  final QuoinIconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final QuoinIconData? secondaryIcon;
  final VoidCallback? onSecondary;
  final String? tertiaryLabel;
  final VoidCallback? onTertiary;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final type = QuoinType.of(context);
    final c = QuoinColors.of(context);
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QuoinSpace.gutter,
        vertical: QuoinSpace.hero,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: QuoinSpace.gutter,
        children: [
          Center(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: CircleBorder(
                  side: BorderSide(color: negative ? c.negative : c.border),
                ),
              ),
              child: SizedBox.square(
                dimension: 72,
                child: Center(
                  child: QuoinIcon(
                    icon,
                    size: QuoinIconSize.large,
                    color: negative ? c.negative : c.body,
                  ),
                ),
              ),
            ),
          ),
          Column(
            spacing: QuoinSpace.s,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: type.title.copyWith(fontWeight: FontWeight.w400),
                ),
              ),
              Text(
                body,
                textAlign: TextAlign.center,
                style: type.secondary.copyWith(color: c.muted),
              ),
            ],
          ),
          if (actionLabel != null || secondaryLabel != null)
            Padding(
              padding: const EdgeInsets.only(top: QuoinSpace.tight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: QuoinSpace.row,
                children: [
                  if (actionLabel case final label?)
                    FilledButton(onPressed: onAction, child: Text(label)),
                  if (secondaryLabel case final label?)
                    OutlinedButton.icon(
                      onPressed: onSecondary,
                      icon: switch (secondaryIcon) {
                        final icon? => QuoinIcon(icon),
                        null => null,
                      },
                      label: Text(label),
                    ),
                  if (tertiaryLabel case final label?)
                    TextButton(onPressed: onTertiary, child: Text(label)),
                ],
              ),
            ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, box) => Center(
        child: box.hasBoundedHeight
            ? SingleChildScrollView(child: content)
            : content,
      ),
    );
  }
}
