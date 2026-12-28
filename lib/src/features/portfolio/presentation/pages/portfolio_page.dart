import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/app/router.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/features/portfolio/domain/entities/holding_order.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_overview.dart';
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/category_sheet.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/portfolio_view.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/sample_actions.dart';
import 'package:quoin/src/features/settings/presentation/providers/settings_providers.dart';
import 'package:quoin/src/features/settings/presentation/widgets/kraken_prices_sheet.dart';
import 'package:quoin/src/features/sync/presentation/widgets/sync_actions.dart';
import 'package:quoin/src/ui/atoms/quoin_chip.dart';
import 'package:quoin/src/ui/atoms/quoin_link_pill.dart';
import 'package:quoin/src/ui/molecules/empty_state.dart';
import 'package:quoin/src/ui/molecules/group_header.dart';
import 'package:quoin/src/ui/molecules/notice_row.dart';
import 'package:quoin/src/ui/molecules/position_row.dart';
import 'package:quoin/src/ui/molecules/stat_columns.dart';
import 'package:quoin/src/ui/organisms/quoin_dropdown.dart';
import 'package:quoin/src/ui/templates/quoin_page.dart';

class PortfolioPage extends ConsumerStatefulWidget {
  const PortfolioPage({super.key});

  @override
  ConsumerState<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends ConsumerState<PortfolioPage> {
  var _order = HoldingOrder.value;
  final _chips = ScrollController();
  final _chipKeys = <String?, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    if (ref.read(categoryFilterProvider).reveal) _reveal();
  }

  @override
  void dispose() {
    _chips.dispose();
    super.dispose();
  }

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final list = PrimaryScrollController.maybeOf(context);
    if (list != null && list.hasClients && list.offset > 0) {
      list.jumpTo(0);
      return _reveal();
    }
    final chip =
        _chipKeys[ref.read(categoryFilterProvider).category]?.currentContext;
    final box = chip?.findRenderObject();
    if (chip == null || box is! RenderBox) return;
    final chips = _chips.position;
    final fits = box.size.width <= chips.viewportDimension;
    chips.ensureVisible(box, alignment: fits ? 0.5 : 0);
    final fold =
        MediaQuery.sizeOf(context).height -
        MediaQuery.paddingOf(context).bottom;
    if (box.localToGlobal(Offset(0, box.size.height)).dy > fold) {
      list?.position.ensureVisible(box);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(categoryFilterProvider, (_, filter) {
      if (filter.reveal) _reveal();
    });
    return PortfolioView(
      title: l10n.tabPortfolio,
      overview: ref.watch(portfolioOverviewProvider),
      onRefresh: () => refreshPrices(context, ref),
      empty: EmptyState(
        icon: QuoinIcons.portfolio,
        title: l10n.emptyPortfolioTitle,
        body: l10n.emptyPortfolioBody,
        actionLabel: l10n.importCsv,
        onAction: () => context.push(Routes.import),
        secondaryLabel: l10n.syncPair,
        secondaryIcon: QuoinIcons.pair,
        onSecondary: () => context.push(Routes.pair),
        tertiaryLabel: l10n.sampleTry,
        onTertiary: () => loadSample(context, ref),
      ),
      builder: (overview) => QuoinPage.list(
        title: l10n.tabPortfolio,
        onRefresh: () => refreshPrices(context, ref),
        subtitle: Text(l10n.portfolioPositions(overview.holdings.length)),
        children: _content(context, overview),
      ),
    );
  }

  List<Widget> _content(BuildContext context, PortfolioOverview overview) {
    final l10n = AppLocalizations.of(context);
    final format = QuoinFormat.of(context);
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final summary = overview.summary;

    final categories = {for (final h in overview.holdings) h.category};
    final filter = ref.watch(categoryFilterProvider).category;
    final category = categories.contains(filter) ? filter : null;
    final pick = ref.read(categoryFilterProvider.notifier).pick;
    final shown = sortHoldings([
      for (final h in overview.holdings)
        if (category == null || h.category == category) h,
    ], _order);

    final orders = {
      HoldingOrder.value: l10n.portfolioSortValue,
      HoldingOrder.gain: l10n.portfolioSortGain,
      HoldingOrder.name: l10n.portfolioSortName,
    };

    final result = summary.returnPct;
    final resultSign = summary.unrealizedPnL.amount.sign;
    String detail(Holding h) => quantityText(l10n, format, h);
    final unclassified = [
      for (final h in overview.holdings)
        if (h.category == otherCategory) h,
    ];
    Dec? weightOf(String category) => overview.allocation
        .where((s) => s.category == category)
        .firstOrNull
        ?.weight;

    return [
      StatColumns(
        stats: [
          (
            label: l10n.portfolioValue,
            value: format.money(summary.totalValue),
            sign: 0,
          ),
          (
            label: l10n.portfolioCost,
            value: format.money(summary.totalInvested),
            sign: 0,
          ),
          (
            label: l10n.portfolioResult,
            value: format.percent(result ?? Dec.zero, signed: true),
            sign: result == null ? 0 : resultSign,
          ),
        ],
      ),
      ...unconvertibleNote(context, overview),
      if (!ref.watch(krakenPricesProvider) &&
          overview.holdings.any((h) => h.type == 'CRYPTO' && !h.isPriced)) ...[
        const SizedBox(height: QuoinSpace.gutter),
        NoticeRow(
          text: l10n.krakenInvite,
          action: l10n.krakenTurnOn,
          onTap: () => openKrakenPrices(context, ref),
        ),
      ],
      if (unclassified.isNotEmpty) ...[
        const SizedBox(height: QuoinSpace.gutter),
        NoticeRow(
          text: l10n.portfolioUnclassified(unclassified.length),
          action: l10n.categoryClassify,
          onTap: () => classifyInstruments(context, [
            for (final h in unclassified)
              Instrument(id: h.instrumentId, name: h.name, type: h.type),
          ]),
        ),
      ],
      const SizedBox(height: QuoinSpace.gutter),
      SingleChildScrollView(
        controller: _chips,
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          spacing: QuoinSpace.s,
          children: [
            QuoinChip.text(
              key: _chipKeys[null] ??= GlobalKey(),
              label: l10n.portfolioAll,
              count: overview.holdings.length,
              selected: category == null,
              onTap: () => pick(null),
            ),
            for (final key in categories)
              QuoinChip.text(
                key: _chipKeys[key] ??= GlobalKey(),
                label: categoryLabel(l10n, key),
                count: overview.holdings.where((h) => h.category == key).length,
                selected: key == category,
                onTap: () => pick(key),
              ),
          ],
        ),
      ),
      const SizedBox(height: QuoinSpace.m),
      Wrap(
        spacing: QuoinSpace.s,
        runSpacing: QuoinSpace.s,
        alignment: WrapAlignment.spaceBetween,
        children: [
          QuoinDropdown<HoldingOrder>(
            label: l10n.portfolioSort,
            value: _order,
            options: [
              for (final MapEntry(:key, :value) in orders.entries)
                (value: key, label: value),
            ],
            icon: QuoinIcons.sort,
            onChanged: (order) => setState(() => _order = order),
          ),
          QuoinLinkPill(
            icon: QuoinIcons.movements,
            label: l10n.movementsTitle,
            onTap: () => context.push(Routes.movements),
          ),
        ],
      ),
      if (shown.isEmpty) ...[
        const SizedBox(height: QuoinSpace.m),
        Text(
          l10n.portfolioNoneInCategory,
          style: type.secondary.copyWith(color: c.muted),
        ),
      ] else ...[
        const SizedBox(height: QuoinSpace.s),
        PositionList(
          children: [
            if (category != null)
              for (final h in shown) holdingRow(context, h, detail: detail(h))
            else
              for (final group in groupByCategory(
                shown,
                overview.allocation,
              )) ...[
                GroupHeader(
                  label: categoryLabel(l10n, group.category),
                  total: switch (group.value) {
                    final value? => [
                      format.money(value),
                      if (weightOf(group.category) case final w?)
                        format.percent(w, decimals: 0, floorNonZero: true),
                    ].join(' · '),
                    null => null,
                  },
                ),
                for (final h in group.holdings)
                  holdingRow(context, h, detail: detail(h)),
              ],
          ],
        ),
      ],
    ];
  }
}
