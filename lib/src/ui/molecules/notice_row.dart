import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';

/// A bordered notice with one action: the text takes the free width and the
/// action sits at the end, or under it, at the end, when it does not fit.
/// The whole row is the tap target, so it never grows to make room for one.
class NoticeRow extends StatelessWidget {
  const NoticeRow({
    super.key,
    required this.text,
    required this.action,
    required this.onTap,
  });

  final String text;
  final String action;
  final VoidCallback onTap;

  /// How far the inner end sits short of the card's padding. The chevron's
  /// stroke ends 8.25 of its 24 units before its box and the info circle's
  /// starts 1.25 in, so the end padding is trimmed by the difference to put
  /// both inks the same distance from the border.
  static const endTrim =
      QuoinIconSize.small * 8.25 / 24 - QuoinIconSize.row * 1.25 / 24;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final actionStyle = type.secondary.copyWith(color: c.muted);
    return Semantics(
      container: true,
      button: true,
      onTap: onTap,
      label: '$text, $action',
      excludeSemantics: true,
      child: Material(
        animationDuration: Duration.zero,
        type: MaterialType.transparency,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QuoinRadius.compact),
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                QuoinSpace.card,
                QuoinSpace.m,
                QuoinSpace.card - endTrim,
                QuoinSpace.m,
              ),
              child: Row(
                spacing: QuoinSpace.row,
                children: [
                  QuoinIcon(
                    QuoinIcons.info,
                    size: QuoinIconSize.row,
                    color: c.body,
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final message = Text(text, style: type.row);
                        final link = _Action(
                          label: action,
                          style: actionStyle,
                          chevron: c.faint,
                        );
                        final width = _actionWidth(context, actionStyle);
                        // Beside the text only while the text keeps at
                        // least half the row; past that it would wrap into
                        // a narrow column, so the action takes its own line.
                        if (width <= constraints.maxWidth / 2) {
                          return Row(
                            spacing: QuoinSpace.row,
                            children: [
                              Expanded(child: message),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: width.ceilToDouble(),
                                ),
                                child: link,
                              ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: QuoinSpace.s,
                          children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                end: endTrim,
                              ),
                              child: message,
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: link,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _actionWidth(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: action,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width + QuoinSpace.row + QuoinIconSize.small;
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.style,
    required this.chevron,
  });

  final String label;
  final TextStyle style;
  final Color chevron;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: QuoinSpace.row,
    children: [
      Flexible(
        child: Text(label, textAlign: TextAlign.end, style: style),
      ),
      QuoinIcon(
        QuoinIcons.chevronRight,
        size: QuoinIconSize.small,
        color: chevron,
      ),
    ],
  );
}
