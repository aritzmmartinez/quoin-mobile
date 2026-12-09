import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';

class DisplayFigure extends StatelessWidget {
  const DisplayFigure(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final type = QuoinType.of(context);
    final c = QuoinColors.of(context);
    final decimal = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    ).symbols.DECIMAL_SEP;
    final at = text.lastIndexOf(decimal);
    final split = at > 0 && at + 1 < text.length && _isDigit(text[at + 1]);
    final head = split ? text.substring(0, at) : text;
    final tail = split ? text.substring(at) : '';
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: head),
            if (tail.isNotEmpty)
              TextSpan(
                text: tail,
                style: type.displayTail.copyWith(color: color ?? c.muted),
              ),
          ],
        ),
        semanticsLabel: spoken(context, text),
        maxLines: 1,
        softWrap: false,
        style: type.display.copyWith(color: color ?? c.text),
      ),
    );
  }

  static bool _isDigit(String char) =>
      char.codeUnitAt(0) >= 0x30 && char.codeUnitAt(0) <= 0x39;
}
