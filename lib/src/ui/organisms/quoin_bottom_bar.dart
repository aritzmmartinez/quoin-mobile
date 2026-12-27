import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/ui/atoms/pressable.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';
import 'package:quoin/src/ui/organisms/quoin_bar_surface.dart';

class QuoinBarItem {
  const QuoinBarItem({required this.icon, required this.label});

  final QuoinIconData icon;
  final String label;
}

enum QuoinBarActionPlacement { center, leading, trailing, above }

class QuoinBottomBar extends StatelessWidget {
  const QuoinBottomBar({
    super.key,
    required this.items,
    required this.currentIndex,
    this.position,
    required this.onSelected,
    required this.addIcon,
    required this.addLabel,
    required this.onAdd,
    this.placement = QuoinBarActionPlacement.trailing,
    this.style = QuoinBarStyle.blur,
  }) : assert(items.length == 4);

  static const double gap = 10;

  final List<QuoinBarItem> items;
  final int currentIndex;

  final ValueListenable<double>? position;
  final ValueChanged<int> onSelected;
  final QuoinIconData addIcon;
  final String addLabel;
  final VoidCallback onAdd;
  final QuoinBarActionPlacement placement;
  final QuoinBarStyle style;

  @override
  Widget build(BuildContext context) {
    final inline = placement == QuoinBarActionPlacement.center;
    Widget item(int i) => Expanded(
      child: _BarButton(
        item: items[i],
        selected: i == currentIndex,
        onTap: () {
          HapticFeedback.selectionClick();
          onSelected(i);
        },
      ),
    );

    final pill = QuoinBarSurface(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: QuoinSpace.m),
        child: LayoutBuilder(
          builder: (context, box) {
            final inlineWidth = inline ? _InlineAddButton.size : 0.0;
            return Stack(
              children: [
                _SlidingPill(
                  index: currentIndex,
                  position: position,
                  tabWidth: (box.maxWidth - inlineWidth) / 4,
                  inlineWidth: inlineWidth,
                ),
                Row(
                  children: [
                    item(0),
                    item(1),
                    if (inline)
                      _InlineAddButton(
                        icon: addIcon,
                        label: addLabel,
                        onTap: onAdd,
                      ),
                    item(2),
                    item(3),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
    final detached = _DetachedAddButton(
      icon: addIcon,
      label: addLabel,
      onTap: onAdd,
    );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        QuoinSpace.card,
        0,
        QuoinSpace.card,
        QuoinSpace.m,
      ),
      // The bar keeps its height: text inside it scales only to 1.3.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: QuoinBarLayer(
          style: style,
          child: switch (placement) {
            QuoinBarActionPlacement.center => pill,
            QuoinBarActionPlacement.leading => Row(
              spacing: gap,
              children: [
                detached,
                Expanded(child: pill),
              ],
            ),
            QuoinBarActionPlacement.trailing => Row(
              spacing: gap,
              children: [
                Expanded(child: pill),
                detached,
              ],
            ),
            QuoinBarActionPlacement.above => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: gap,
              children: [detached, pill],
            ),
          },
        ),
      ),
    );
  }
}

class _SlidingPill extends StatefulWidget {
  const _SlidingPill({
    required this.index,
    required this.position,
    required this.tabWidth,
    required this.inlineWidth,
  });

  final int index;
  final ValueListenable<double>? position;
  final double tabWidth;

  /// The add button's width when it sits between the second and third tab.
  final double inlineWidth;

  @override
  State<_SlidingPill> createState() => _SlidingPillState();
}

class _SlidingPillState extends State<_SlidingPill>
    with SingleTickerProviderStateMixin {
  static final _spring = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 400),
    bounce: 0.2,
  );

  late final _position = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );

  @override
  void initState() {
    super.initState();
    widget.position?.addListener(_follow);
  }

  void _follow() => _position.value = widget.position!.value;

  @override
  void didUpdateWidget(_SlidingPill old) {
    super.didUpdateWidget(old);
    if (widget.position != old.position) {
      old.position?.removeListener(_follow);
      widget.position?.addListener(_follow);
    }
    if (widget.index == old.index) return;
    final target = widget.index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _position.value = target;
    } else {
      _position.animateWith(
        SpringSimulation(_spring, _position.value, target, _position.velocity),
      );
    }
  }

  @override
  void dispose() {
    widget.position?.removeListener(_follow);
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    return AnimatedBuilder(
      animation: _position,
      builder: (context, pill) {
        final t = _position.value;
        final start =
            t * widget.tabWidth + widget.inlineWidth * clampDouble(t - 1, 0, 1);
        return PositionedDirectional(
          start: start,
          top: 0,
          bottom: 0,
          width: widget.tabWidth,
          child: pill!,
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QuoinSpace.xxs,
          vertical: QuoinSpace.s,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: c.selected,
            shape: const StadiumBorder(),
          ),
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final QuoinBarItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    // Over a dark row the light bar turns grey, where `muted` falls short of
    // 4.5:1; the active tab then stands apart by its weight and its pill too.
    final idle = Theme.of(context).brightness == Brightness.dark
        ? c.muted
        : c.body;
    final color = selected ? c.accent : idle;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        child: SizedBox(
          height: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: QuoinSpace.xs,
            children: [
              QuoinIcon(item.icon, size: 22, color: color),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: QuoinType.of(context).small.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineAddButton extends StatelessWidget {
  const _InlineAddButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  static const size = 44.0;

  final QuoinIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        child: Pressable(
          onTap: onTap,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: c.accent,
              shape: const CircleBorder(),
            ),
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: QuoinIcon(
                  icon,
                  size: QuoinIconSize.tile,
                  color: c.onAccent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The add button as a circle of its own, as high as the pill.
class _DetachedAddButton extends StatelessWidget {
  const _DetachedAddButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final QuoinIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        child: Pressable(
          onTap: onTap,
          child: QuoinBarSurface.circle(
            child: Center(
              child: QuoinIcon(
                icon,
                size: QuoinIconSize.large,
                color: QuoinColors.of(context).text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
