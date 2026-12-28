import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/ui/atoms/quoin_circle_button.dart';

class QuoinPage extends StatelessWidget {
  const QuoinPage({
    super.key,
    required this.title,
    required Widget this.body,
    this.leading,
    this.trailing,
    this.subtitle,
    this.center,
    this.subheader,
    this.actions = const [],
    this.onRefresh,
  }) : children = null,
       itemCount = 0,
       itemBuilder = null,
       card = false;

  const QuoinPage.list({
    super.key,
    required this.title,
    required List<Widget> this.children,
    this.leading,
    this.trailing,
    this.subtitle,
    this.center,
    this.subheader,
    this.actions = const [],
    this.onRefresh,
  }) : body = null,
       itemCount = 0,
       itemBuilder = null,
       card = false;

  const QuoinPage.lazy({
    super.key,
    required this.title,
    required List<Widget> header,
    required this.itemCount,
    required IndexedWidgetBuilder this.itemBuilder,
    this.leading,
    this.trailing,
    this.subtitle,
    this.center,
    this.subheader,
    this.actions = const [],
    this.onRefresh,
    this.card = true,
  }) : body = null,
       children = header;

  final String title;
  final Widget? body;
  final List<Widget>? children;
  final int itemCount;
  final IndexedWidgetBuilder? itemBuilder;
  final Widget? leading;
  final Widget? trailing;
  final Widget? subtitle;
  final Widget? center;
  final Widget? subheader;
  final List<Widget> actions;
  final bool card;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    final leading =
        this.leading ?? (canPop ? QuoinCircleButton.back(context) : null);
    final bottom = actions.isEmpty ? MediaQuery.paddingOf(context).bottom : 0.0;
    final page = SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (leading != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                QuoinSpace.gutter,
                QuoinSpace.s,
                QuoinSpace.gutter,
                0,
              ),
              child: Row(
                spacing: QuoinSpace.m,
                children: [
                  leading,
                  if (center case final center?) ...[
                    Expanded(
                      child: Center(
                        child: DefaultTextStyle.merge(
                          style: QuoinType.of(context).secondary
                              .copyWith(color: QuoinColors.of(context).muted),
                          textAlign: TextAlign.center,
                          child: center,
                        ),
                      ),
                    ),
                    trailing ?? const SizedBox(width: QuoinCircleButton.extent),
                  ] else if (trailing case final trailing?)
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: trailing,
                      ),
                    ),
                ],
              ),
            ),
          if (title.isNotEmpty ||
              subtitle != null ||
              (leading == null && trailing != null))
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                QuoinSpace.gutter,
                leading == null ? QuoinSpace.m : QuoinSpace.card,
                leading != null || trailing == null
                    ? QuoinSpace.gutter
                    : QuoinSpace.s,
                subheader == null ? QuoinSpace.section : QuoinSpace.s,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: QuoinSpace.xs,
                      children: [
                        if (title.isNotEmpty)
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: QuoinType.of(context).heading,
                            ),
                          ),
                        if (subtitle case final subtitle?)
                          DefaultTextStyle.merge(
                            style: QuoinType.of(context).secondary
                                .copyWith(color: QuoinColors.of(context).muted),
                            child: subtitle,
                          ),
                      ],
                    ),
                  ),
                  if (leading == null) ?trailing,
                ],
              ),
            ),
          if (leading != null &&
              title.isEmpty &&
              subtitle == null &&
              subheader == null)
            const SizedBox(height: QuoinSpace.card),
          if (subheader case final subheader?)
            Padding(
              padding: EdgeInsets.fromLTRB(
                QuoinSpace.gutter,
                title.isEmpty ? QuoinSpace.card : 0,
                QuoinSpace.gutter,
                title.isEmpty ? QuoinSpace.block : QuoinSpace.m,
              ),
              child: subheader,
            ),
          Expanded(
            child: actions.isEmpty
                ? _refreshable(_content(context, bottom))
                : Stack(
                    children: [
                      _refreshable(_content(context, bottom)),
                      // The list runs into the buttons rather than stopping
                      // dead at them, so more below still shows.
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: SizedBox(
                              height: QuoinSpace.block,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      QuoinColors.of(context).bg
                                          .withValues(alpha: 0),
                                      QuoinColors.of(context).bg,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          if (actions.isNotEmpty) _Actions(actions: actions),
        ],
      ),
    );
    // A Scaffold's Material fades its text style for 200 ms when the theme
    // changes: old ink on the new background, and every text built again.
    return DefaultTextStyle(
      style: Theme.of(context).textTheme.bodyMedium!,
      child: page,
    );
  }

  Widget _content(BuildContext context, double bottom) {
    final children = this.children;
    final physics = onRefresh == null
        ? null
        : const AlwaysScrollableScrollPhysics();
    final padding = EdgeInsets.fromLTRB(
      QuoinSpace.gutter,
      0,
      QuoinSpace.gutter,
      (actions.isEmpty ? QuoinSpace.gutter : QuoinSpace.block) + bottom,
    );
    return switch ((children, itemBuilder)) {
      (null, _) when onRefresh != null => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          physics: physics,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Padding(
              padding: EdgeInsets.only(bottom: bottom),
              child: body,
            ),
          ),
        ),
      ),
      (null, _) => Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: body,
      ),
      (final children?, null) => ListView(
        physics: physics,
        padding: padding,
        children: children,
      ),
      (final children?, final build?) => CustomScrollView(
        physics: physics,
        slivers: [
          SliverPadding(
            padding: padding.copyWith(bottom: 0),
            sliver: SliverList.list(children: children),
          ),
          SliverPadding(
            padding: padding,
            sliver: itemCount == 0
                ? null
                : !card
                ? SliverList.builder(itemCount: itemCount, itemBuilder: build)
                : DecoratedSliver(
                    decoration: _cardDecoration(context),
                    sliver: SliverList.builder(
                      itemCount: itemCount,
                      itemBuilder: (context, i) =>
                          _cardRow(i, build(context, i)),
                    ),
                  ),
          ),
        ],
      ),
    };
  }

  ShapeDecoration _cardDecoration(BuildContext context) {
    final c = QuoinColors.of(context);
    return ShapeDecoration(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(QuoinRadius.card),
        side: BorderSide(color: c.borderSubtle),
      ),
    );
  }

  Widget _cardRow(int i, Widget row) {
    const corner = Radius.circular(QuoinRadius.card);
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: i == 0 ? corner : Radius.zero,
        bottom: i == itemCount - 1 ? corner : Radius.zero,
      ),
      child: Material(type: MaterialType.transparency, child: row),
    );
  }

  Widget _refreshable(Widget content) => switch (onRefresh) {
    final refresh? => RefreshIndicator(onRefresh: refresh, child: content),
    null => content,
  };
}

class _Actions extends StatelessWidget {
  const _Actions({required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          QuoinSpace.gutter,
          QuoinSpace.m,
          QuoinSpace.gutter,
          QuoinSpace.gutter,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: QuoinSpace.s,
          children: actions,
        ),
      ),
    );
  }
}
