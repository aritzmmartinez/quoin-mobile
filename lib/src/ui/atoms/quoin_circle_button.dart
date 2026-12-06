import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';

class QuoinCircleButton extends StatelessWidget {
  const QuoinCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  factory QuoinCircleButton.back(BuildContext context) => QuoinCircleButton(
    icon: QuoinIcons.back,
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: () => Navigator.of(context).maybePop(),
  );

  factory QuoinCircleButton.close(BuildContext context) => QuoinCircleButton(
    icon: QuoinIcons.close,
    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
    onPressed: () => Navigator.of(context).maybePop(),
  );

  static const double extent = 44;

  final QuoinIconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    return IconButton.outlined(
      icon: QuoinIcon(icon, color: c.body),
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(extent),
        minimumSize: const Size.square(extent),
        side: BorderSide(color: c.border),
      ),
    );
  }
}
