import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';

class QuoinSectionLabel extends StatelessWidget {
  const QuoinSectionLabel(
    this.text, {
    super.key,
    this.action,
    this.padding = const EdgeInsets.only(
      top: QuoinSpace.section,
      bottom: QuoinSpace.row,
    ),
  }) : _heading = false;

  const QuoinSectionLabel.heading(
    this.text, {
    super.key,
    this.action,
    this.padding = const EdgeInsets.only(
      top: QuoinSpace.block,
      bottom: QuoinSpace.m,
    ),
  }) : _heading = true;

  final String text;
  final Widget? action;
  final EdgeInsetsGeometry padding;
  final bool _heading;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      child: _heading
          ? Text(text, style: QuoinType.of(context).subhead)
          : Text(
              text.toUpperCase(),
              style: QuoinType.of(context).section
                  .copyWith(color: QuoinColors.of(context).muted),
            ),
    );
    final row = QuoinType.largeText(context) && action != null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: QuoinSpace.xs,
            children: [title, action!],
          )
        : Row(
            children: [
              Expanded(child: title),
              ?action,
            ],
          );
    if (!_heading) return Padding(padding: padding, child: row);
    return Padding(
      padding: padding.resolve(TextDirection.ltr).copyWith(bottom: 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: QuoinColors.of(context).borderSubtle),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            top: QuoinSpace.gutter,
            bottom: padding.resolve(TextDirection.ltr).bottom,
          ),
          child: row,
        ),
      ),
    );
  }
}
