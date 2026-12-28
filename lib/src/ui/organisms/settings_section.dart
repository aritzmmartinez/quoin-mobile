import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/ui/atoms/quoin_section_label.dart';
import 'package:quoin/src/ui/molecules/settings_row.dart';

class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key, required this.title, required this.rows});

  final String title;
  final List<SettingsRow> rows;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuoinSectionLabel(
          title,
          padding: const EdgeInsetsDirectional.only(
            start: QuoinSpace.xs,
            bottom: QuoinSpace.row,
          ),
        ),
        Material(
          animationDuration: Duration.zero,
          color: c.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(QuoinRadius.card),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: QuoinSpace.xxs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, row) in rows.indexed) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: QuoinSpace.m,
                      endIndent: QuoinSpace.m,
                      color: c.borderSubtle,
                    ),
                  row,
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
