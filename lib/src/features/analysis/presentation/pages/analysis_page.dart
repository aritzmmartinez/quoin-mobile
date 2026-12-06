import 'dart:math' as math;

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
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';
import 'package:quoin/src/features/tax/presentation/providers/tax_providers.dart';
import 'package:quoin/src/features/tax/presentation/widgets/territory_names.dart';
import 'package:quoin/src/ui/atoms/quoin_card.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';
import 'package:quoin/src/ui/atoms/quoin_section_label.dart';
import 'package:quoin/src/ui/molecules/icon_tile.dart';
import 'package:quoin/src/ui/molecules/settings_row.dart';
import 'package:quoin/src/ui/organisms/settings_section.dart';
import 'package:quoin/src/ui/templates/quoin_page.dart';

class AnalysisPage extends ConsumerWidget {
  const AnalysisPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final report = switch (ref.watch(realizedReportProvider).value) {
      Ok(:final value) => value,
      _ => null,
    };
    final movements = switch (ref.watch(movementsProvider).value) {
      Ok(:final value) => value.rows.length,
      _ => null,
    };
    final year = report?.defaultYear;
    final firstSale = report?.sales
        .map((s) => s.year)
        .fold<int?>(null, (min, y) => min == null ? y : math.min(min, y));
    final tools = <(QuoinIconData, String, String)>[
      (QuoinIcons.projection, l10n.toolProjection, l10n.toolProjectionHint),
      (
        QuoinIcons.opportunityCost,
        l10n.toolOpportunityCost,
        l10n.toolOpportunityCostHint,
      ),
      (QuoinIcons.ter, l10n.toolTer, l10n.toolTerHint),
      (QuoinIcons.rebalance, l10n.toolRebalance, l10n.toolRebalanceHint),
    ];

    return QuoinPage.list(
      title: l10n.tabAnalysis,
      subtitle: report == null
          ? null
          : Text(
              l10n.analysisResidence(taxResidenceName(l10n, report.residence)),
            ),
      children: [
        if (report != null && year != null)
          _TaxSummary(view: report.taxYear(year)),
        const SizedBox(height: QuoinSpace.section),
        SettingsSection(
          title: l10n.analysisHistory,
          rows: [
            SettingsRow(
              icon: QuoinIcons.realized,
              label: l10n.realizedTabSales,
              subtitle: firstSale == null
                  ? null
                  : l10n.analysisSales(report!.sales.length, firstSale),
              onTap: () => context.push(Routes.realized),
            ),
            SettingsRow(
              icon: QuoinIcons.movements,
              label: l10n.movementsTitle,
              subtitle: movements == null
                  ? null
                  : l10n.analysisMovements(movements),
              onTap: () => context.push(Routes.movements),
            ),
          ],
        ),
        QuoinSectionLabel(l10n.analysisTools),
        _ToolGrid(tools: tools),
      ],
    );
  }
}

class _TaxSummary extends StatelessWidget {
  const _TaxSummary({required this.view});

  final TaxYearView view;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = QuoinFormat.of(context);
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final gains = view.netSavingsBase;
    final income = view.savingsIncome.pool.finalNet;
    final parts = [
      (l10n.analysisGains, gains, c.accent),
      (l10n.analysisIncome, income, c.dn3),
    ];
    final weights = [for (final (_, v, _) in parts) maxDec(v, Dec.zero)];
    final total = weights.fold(Dec.zero, (a, b) => a + b);
    String money(Dec value) => format.money(Money.of(value));

    return QuoinCard(
      onTap: () => context.push(Routes.realizedTax.toString()),
      padding: const EdgeInsets.all(QuoinSpace.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: QuoinSpace.section,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.analysisSummary(view.year),
                  style: type.rowStrong,
                ),
              ),
              QuoinIcon(
                QuoinIcons.chevronRight,
                size: QuoinIconSize.small,
                color: c.faint,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: QuoinSpace.xs,
            children: [
              Text(l10n.taxBase, style: type.small.copyWith(color: c.muted)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  money(view.savingsBase),
                  semanticsLabel: spoken(context, money(view.savingsBase)),
                  maxLines: 1,
                  style: type.title.mono.copyWith(fontWeight: FontWeight.w300),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: QuoinSpace.row,
            children: [
              if (total.isPositive)
                ExcludeSemantics(
                  child: SizedBox(
                    height: QuoinSpace.s,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 3,
                      children: [
                        for (final (i, (_, _, color)) in parts.indexed)
                          if (weights[i].isPositive)
                            Expanded(
                              flex: math.max(
                                1,
                                (weights[i].toDouble() /
                                        total.toDouble() *
                                        1000)
                                    .round(),
                              ),
                              child: DecoratedBox(
                                decoration: ShapeDecoration(
                                  color: color,
                                  shape: const StadiumBorder(),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              for (final (label, value, color) in parts)
                MergeSemantics(
                  child: Row(
                    spacing: QuoinSpace.s,
                    children: [
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          color: color,
                          shape: const CircleBorder(),
                        ),
                        child: const SizedBox.square(dimension: QuoinSpace.s),
                      ),
                      Expanded(
                        child: Text(
                          label,
                          style: type.secondary.copyWith(color: c.body),
                        ),
                      ),
                      Text(
                        money(value),
                        semanticsLabel: spoken(context, money(value)),
                        style: type.secondary.mono,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (view.quota case final quota?)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: QuoinSpace.m),
                child: MergeSemantics(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.analysisTax,
                          style: type.secondary.copyWith(color: c.muted),
                        ),
                      ),
                      Text(
                        format.money(quota),
                        semanticsLabel: spoken(context, format.money(quota)),
                        style: type.rowStrong.mono,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ToolGrid extends StatelessWidget {
  const _ToolGrid({required this.tools});

  final List<(QuoinIconData, String, String)> tools;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    Widget tile((QuoinIconData, String, String) tool) {
      final (icon, title, hint) = tool;
      return QuoinCard(
        padding: const EdgeInsets.all(QuoinSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: QuoinSpace.m,
          children: [
            IconTile(icon: icon),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: QuoinSpace.xs,
              children: [
                Text(title, style: type.rowStrong),
                Text(hint, style: type.small.copyWith(color: c.muted)),
              ],
            ),
            Text(l10n.comingSoon, style: type.small.copyWith(color: c.faint)),
          ],
        ),
      );
    }

    final perRow = QuoinType.largeText(context) ? 1 : 2;
    return Column(
      spacing: QuoinSpace.s,
      children: [
        for (var i = 0; i < tools.length; i += perRow)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: QuoinSpace.s,
              children: [
                for (final tool in tools.skip(i).take(perRow))
                  Expanded(child: tile(tool)),
              ],
            ),
          ),
      ],
    );
  }
}
