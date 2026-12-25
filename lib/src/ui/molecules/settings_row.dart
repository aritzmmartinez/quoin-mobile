import 'package:flutter/material.dart';

import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    this.icon,
    required this.label,
    this.subtitle,
    this.value,
    this.onTap,
    this.comingSoon = false,
    this.valueIsFigure = false,
    this.inset = true,
    this.toggled,
    this.onToggle,
    this.control,
  }) : assert(!comingSoon || onTap == null),
       assert(toggled == null || (onTap == null && value == null));

  final QuoinIconData? icon;
  final String label;
  final String? subtitle;
  final String? value;
  final VoidCallback? onTap;
  final bool comingSoon;
  final bool valueIsFigure;
  final bool inset;
  final bool? toggled;
  final Widget? control;
  final ValueChanged<bool>? onToggle;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final stacked = QuoinType.largeText(context);
    final toggled = this.toggled;
    final onToggle = this.onToggle;
    final onTap = toggled == null
        ? this.onTap
        : onToggle == null
        ? null
        : () => onToggle(!toggled);
    final valueText = value == null
        ? null
        : Text(
            value!,
            textAlign: stacked ? TextAlign.start : TextAlign.end,
            maxLines: stacked ? null : 1,
            overflow: stacked ? null : TextOverflow.ellipsis,
            style: (valueIsFigure ? type.secondary.mono : type.secondary)
                .copyWith(color: c.body),
          );
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: QuoinSpace.xxs,
      children: [
        Text(
          this.label,
          style: type.row.copyWith(color: comingSoon ? c.faint : c.text),
        ),
        if (subtitle case final subtitle?)
          Text(subtitle, style: type.secondary.copyWith(color: c.muted)),
      ],
    );

    final header = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: QuoinSpace.section),
      child: Row(
        spacing: QuoinSpace.m,
        children: [
          if (icon case final icon?)
            ExcludeSemantics(
              child: QuoinIcon(
                icon,
                size: QuoinIconSize.row,
                color: comingSoon ? c.faint : c.muted,
              ),
            ),
          if (stacked)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: QuoinSpace.tight,
                children: [
                  label,
                  ?valueText,
                  if (comingSoon) const _ComingSoonBadge(),
                ],
              ),
            )
          else ...[
            Expanded(child: label),
            if (valueText != null)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                ),
                child: valueText,
              ),
            if (comingSoon) const _ComingSoonBadge(),
          ],
          if (toggled != null)
            ExcludeSemantics(
              child: Switch(value: toggled, onChanged: onToggle),
            )
          else if (onTap != null)
            QuoinIcon(
              QuoinIcons.chevronRight,
              size: QuoinIconSize.small,
              color: c.faint,
            ),
        ],
      ),
    );
    final control = this.control;
    final padding = EdgeInsets.symmetric(horizontal: inset ? QuoinSpace.m : 0);
    final row = MergeSemantics(
      child: Semantics(
        button: onTap != null && toggled == null,
        toggled: toggled,
        enabled: !comingSoon && (toggled == null || onToggle != null),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: padding.copyWith(
              top: _vertical,
              bottom: control == null ? _vertical : QuoinSpace.row,
            ),
            child: header,
          ),
        ),
      ),
    );
    if (control == null) return row;
    // The control stays out of the row's merged node: merged, its options
    // read as one element and TalkBack could neither focus nor pick one.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: padding.copyWith(bottom: _vertical),
          child: control,
        ),
      ],
    );
  }

  static const double _vertical = 13;
}

class _ComingSoonBadge extends StatelessWidget {
  const _ComingSoonBadge();

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QuoinSpace.row,
        vertical: QuoinSpace.xs,
      ),
      decoration: ShapeDecoration(
        color: c.bg,
        shape: StadiumBorder(side: BorderSide(color: c.border)),
      ),
      child: Text(
        AppLocalizations.of(context).comingSoon,
        softWrap: false,
        style: QuoinType.of(context).small.copyWith(color: c.muted),
      ),
    );
  }
}
