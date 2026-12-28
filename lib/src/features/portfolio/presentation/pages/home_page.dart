import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/app/router.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_chart.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_overview.dart';
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/portfolio_chart_section.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/portfolio_view.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/sample_actions.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/valuation_sheet.dart';
import 'package:quoin/src/features/sync/presentation/widgets/sync_actions.dart';
import 'package:quoin/src/features/sync/presentation/widgets/sync_stamp.dart';
import 'package:quoin/src/features/tax/domain/entities/realized_report.dart';
import 'package:quoin/src/features/tax/presentation/providers/tax_providers.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';
import 'package:quoin/src/ui/atoms/quoin_link_pill.dart';
import 'package:quoin/src/ui/atoms/quoin_section_label.dart';
import 'package:quoin/src/ui/molecules/allocation_bar.dart';
import 'package:quoin/src/ui/molecules/empty_state.dart';
import 'package:quoin/src/ui/molecules/notice_row.dart';
import 'package:quoin/src/ui/molecules/position_row.dart';
import 'package:quoin/src/ui/templates/quoin_page.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PortfolioView(
      title: l10n.tabHome,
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
        title: l10n.tabHome,
        subtitle: const SyncStamp(),
        trailing: IconButton.outlined(
          icon: const QuoinIcon(QuoinIcons.sync),
          tooltip: l10n.syncNow,
          onPressed: () => context.push(Routes.sync),
        ),
        onRefresh: () => refreshPrices(context, ref),
        children: [
          if (ref.watch(holdsSampleProvider)) ...[
            NoticeRow(
              text: l10n.sampleNotice,
              action: l10n.sampleClear,
              onTap: () => clearSample(context, ref),
            ),
            const SizedBox(height: QuoinSpace.gutter),
          ],
          ..._content(
            context,
            ref,
            overview,
            switch (ref.watch(portfolioChartProvider).value) {
              Ok(:final value) => value,
              _ => null,
            },
            ref.watch(nowProvider)(),
            switch (ref.watch(realizedReportProvider).value) {
              Ok(:final value) => value,
              _ => null,
            },
          ),
        ],
      ),
    );
  }

  void _openPortfolio(BuildContext context, WidgetRef ref, String? category) {
    ref.read(categoryFilterProvider.notifier).open(category);
    context.go(Routes.portfolio);
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    PortfolioOverview overview,
    PortfolioChart? chart,
    DateTime now,
    RealizedReport? report,
  ) {
    final l10n = AppLocalizations.of(context);
    final format = QuoinFormat.of(context);
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final summary = overview.summary;
    final notice = valuationNotice(l10n, overview);
    final year = report?.defaultYear;

    final links = _links(context, report, year);
    return [
      if (summary.pricedCount == 0) ...[
        Text(l10n.homeTotal, style: type.secondary.copyWith(color: c.muted)),
        const SizedBox(height: QuoinSpace.xs),
        Text(l10n.homeNoPriced, style: type.row.copyWith(color: c.muted)),
        const SizedBox(height: QuoinSpace.section),
        links,
      ] else
        PortfolioChartSection(
          summary: summary,
          chart: chart,
          now: now,
          links: links,
        ),
      if (notice != null) ...[
        const SizedBox(height: QuoinSpace.gutter),
        NoticeRow(
          text: notice,
          action: l10n.noticeReview,
          onTap: () => showValuationSheet(context, overview.issues),
        ),
      ],
      if (overview.allocation.isNotEmpty) ...[
        QuoinSectionLabel.heading(l10n.homeAllocation),
        AllocationBar(
          segments: _segments(
            l10n,
            format,
            overview,
            (category) => _openPortfolio(context, ref, category),
          ),
        ),
        if (overview.allocationAtCost > 0)
          Text(
            l10n.homeAllocationAtCost(overview.allocationAtCost),
            style: type.secondary.copyWith(color: c.muted),
          ),
      ],
      if (overview.top.isNotEmpty) ...[
        QuoinSectionLabel.heading(
          l10n.homePositions,
          padding: const EdgeInsets.only(top: QuoinSpace.block),
          action: QuoinLinkPill(
            label: l10n.homeSeeAll,
            onTap: () => _openPortfolio(context, ref, null),
          ),
        ),
        PositionList(
          children: [
            for (final h in overview.top)
              holdingRow(
                context,
                h,
                detail:
                    '${categoryLabel(l10n, h.category)} · '
                    '${format.percent(h.value.weight!, decimals: 0, floorNonZero: true)}',
                compact: true,
              ),
          ],
        ),
      ],
    ];
  }

  Widget _links(BuildContext context, RealizedReport? report, int? year) {
    final l10n = AppLocalizations.of(context);
    final format = QuoinFormat.of(context);
    final quota = report != null && year != null
        ? report.taxYear(year).quota
        : null;
    final realized = report != null && year != null
        ? format.signedMoney(
            SalesTotals([
              for (final s in report.sales)
                if (s.year == year) s,
            ]).realized,
          )
        : null;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        spacing: QuoinSpace.s,
        children: [
          if (realized != null)
            QuoinLinkPill(
              label: l10n.homeRealized(year!),
              value: realized.text,
              sign: realized.sign,
              onTap: () => context.push(Routes.realized),
            ),
          if (quota != null)
            QuoinLinkPill(
              label: l10n.homeTaxEstimate(year!),
              value: format.money(quota),
              onTap: () => context.push(Routes.realizedTax),
            ),
          QuoinLinkPill(
            label: l10n.movementsTitle,
            onTap: () => context.push(Routes.movements),
          ),
        ],
      ),
    );
  }

  List<AllocationSegment> _segments(
    AppLocalizations l10n,
    QuoinFormat format,
    PortfolioOverview overview,
    ValueChanged<String> onCategory,
  ) {
    AllocationSegment segment(AllocationSlice slice) => AllocationSegment(
      label: categoryLabel(l10n, slice.category),
      fraction: slice.weight.toDouble(),
      percent: format.percent(slice.weight, decimals: 0, floorNonZero: true),
      unclassified: slice.category == otherCategory,
      onTap: () => onCategory(slice.category),
    );
    return [
      for (final slice in overview.allocation)
        if (slice.category != otherCategory) segment(slice),
      for (final slice in overview.allocation)
        if (slice.category == otherCategory) segment(slice),
    ];
  }
}
