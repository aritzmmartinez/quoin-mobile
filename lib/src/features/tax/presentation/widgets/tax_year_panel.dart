import 'package:flutter/material.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/l10n/below_cent.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/portfolio_view.dart';
import 'package:quoin/src/features/tax/domain/entities/realized_report.dart';
import 'package:quoin/src/features/tax/presentation/widgets/citation_text.dart';
import 'package:quoin/src/features/tax/presentation/widgets/tax_sale_sheet.dart';
import 'package:quoin/src/features/tax/presentation/widgets/territory_names.dart';
import 'package:quoin/src/features/tax/presentation/widgets/tax_scale_bar.dart';
import 'package:quoin/src/ui/atoms/quoin_section_label.dart';
import 'package:quoin/src/ui/atoms/display_figure.dart';
import 'package:quoin/src/ui/molecules/count_list.dart';
import 'package:quoin/src/ui/molecules/group_header.dart';
import 'package:quoin/src/ui/molecules/sale_row.dart';

/// One fiscal year of the tax view, by the residence's territory: the
/// estimated tax, what the sales count this year and what takes it to the
/// savings base, the withholdings, how it is worked out, the year's FIFO
/// sales, the deferred losses still waiting, the income pool and the income
/// in kind, which no figure adds. What only explains goes in the sheet.
class TaxYearPanel extends StatelessWidget {
  const TaxYearPanel({
    super.key,
    required this.report,
    required this.view,
    required this.how,
    this.onOpenInstrument,
  });

  final RealizedReport report;
  final TaxYearView view;
  final Widget how;
  final void Function(String instrumentId)? onOpenInstrument;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = QuoinFormat.of(context);
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    String signed(Dec value) => format.signedMoney(Money.of(value)).text;

    final year = view.year;
    final base = view.savingsBase;
    final quota = view.quota;
    final scale = view.scale;
    final pending = view.result.pending;
    final income = view.savingsIncome;
    final withholdings = view.withholdings;
    final inKind = view.inKindIncome;
    final gains = view.carryforward.steps.last;
    final earlier = gains.consumedFromCarryforward;
    final incomeStep = income.pool.steps.last;
    final crossYear = gains.crossOffset;
    final fromOther = gains.absorbedFromOther;
    Widget note(String text, {Color? color}) => Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: QuoinSpace.s),
        child: Text(
          text,
          style: type.secondary.copyWith(color: color ?? c.muted),
        ),
      ),
    );

    Widget total(String text) => Text(
      text,
      semanticsLabel: spoken(context, text),
      style: type.subhead.mono.copyWith(fontWeight: FontWeight.w400),
    );

    final chain = [
      if (!crossYear.isZero) CountEntry(l10n.taxCrossOffset, signed(crossYear)),
      if (earlier.isPositive)
        CountEntry(l10n.taxEarlierLosses, signed(-earlier)),
      if (fromOther.isPositive)
        CountEntry(l10n.taxCrossFromEarlier, signed(-fromOther)),
      if (!income.pool.finalNet.isZero)
        CountEntry(l10n.taxIncomeBalance, signed(income.pool.finalNet)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: QuoinSpace.row,
            children: [
              Text(
                l10n.taxBaseOf(year),
                style: type.secondary.tabular.copyWith(color: c.muted),
              ),
              DisplayFigure(signed(base)),
              if (quota == null)
                Text(
                  l10n.taxNoScaleFor(year),
                  style: type.secondary.copyWith(color: c.muted),
                )
              else
                Wrap(
                  spacing: QuoinSpace.s,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.taxEstimateLine,
                      style: type.row.copyWith(color: c.muted),
                    ),
                    Text(
                      format.money(quota),
                      semanticsLabel: spoken(context, format.money(quota)),
                      style: type.row.mono.copyWith(color: c.text),
                    ),
                    Text(
                      '· ${l10n.taxScaleOf(scale!.year)}',
                      style: type.secondary.copyWith(color: c.muted),
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (scale != null) ...[
          QuoinSectionLabel.heading(
            l10n.taxWhereBase,
            action: Text(
              l10n.taxScaleName(taxTerritoryName(l10n, view.result.territory)),
              style: type.small.copyWith(color: c.muted),
            ),
          ),
          TaxScaleBar(scale: scale, base: base),
        ],
        QuoinSectionLabel.heading(
          l10n.taxGainsTitle,
          action: total(signed(view.netSavingsBase)),
        ),
        CountList(
          entries: [
            CountEntry(l10n.taxSalesResult, signed(view.ownNet)),
            CountEntry(
              l10n.taxDeferredByRepurchase,
              signed(-view.nonComputableSum),
            ),
            CountEntry(l10n.taxDeferredCounting, signed(view.integratedSum)),
            CountEntry(
              l10n.taxCountsThisYear,
              signed(view.computableNet),
              strong: true,
            ),
            // Only what moves the base away from what counts this year, so
            // the jump to the base above is never left unexplained.
            ...?(chain.isEmpty
                ? null
                : [
                    ...chain,
                    CountEntry(l10n.taxBase, signed(base), strong: true),
                  ]),
          ],
        ),
        if (hasIncome(view)) ...[
          QuoinSectionLabel.heading(
            l10n.taxIncomeTitle,
            action: total(signed(income.pool.finalNet)),
          ),
          CountList(
            entries: [
              CountEntry(l10n.taxIncomeCount, '${income.count}'),
              CountEntry(
                l10n.taxIncomeGross,
                format.money(Money.of(income.gross)),
              ),
              if (income.exemptSource != null)
                CountEntry(
                  l10n.taxIncomeExempt,
                  format.money(Money.of(income.exempt)),
                ),
              if (!incomeStep.crossOffset.isZero)
                CountEntry(l10n.taxCrossOffset, signed(incomeStep.crossOffset)),
              if (incomeStep.absorbedFromOther.isPositive)
                CountEntry(
                  l10n.taxCrossFromEarlier,
                  signed(-incomeStep.absorbedFromOther),
                ),
              CountEntry(l10n.taxIncomeFinalNet, signed(income.pool.finalNet)),
            ],
          ),
        ],
        if (withholdings.total.isPositive)
          CountList(
            entries: [
              CountEntry(l10n.taxWithheld, format.money(withholdings.total)),
            ],
          ),
        if (withholdings.interestWithoutWithholding)
          note(l10n.taxInterestWithoutWithholding, color: c.body),
        QuoinSectionLabel.heading(l10n.taxSalesOf(year), action: how),
        if (view.sales.isEmpty)
          note(
            income.count > 0 || inKind.count > 0
                ? l10n.taxEmptyYearIncome
                : l10n.taxEmptyYear,
          )
        else
          for (final gain in view.sales) _saleRow(context, gain),
        if (pending.isNotEmpty) ...[
          GroupHeader(
            label: l10n.taxPendingTitle(year),
            total: signed(view.pendingSum),
          ),
          CountList(
            entries: [
              for (final p in pending)
                CountEntry(
                  report.nameOf(p.instrumentId),
                  deferredText(l10n, format, p.amount),
                  note: l10n.taxPendingLine(
                    format.date(p.acquiredAt, report.zone),
                  ),
                ),
            ],
          ),
        ],
        if (inKind.count > 0) ...[
          GroupHeader(label: l10n.taxInKindTitle),
          CountList(
            entries: [
              CountEntry(l10n.taxInKindCount, '${inKind.count}'),
              CountEntry(l10n.taxInKindGross, format.money(inKind.gross)),
              CountEntry(l10n.taxInKindWithheld, format.money(inKind.withheld)),
            ],
          ),
        ],
        const SizedBox(height: QuoinSpace.section),
      ],
    );
  }

  Widget _saleRow(BuildContext context, RealizedGainDetail gain) {
    final l10n = AppLocalizations.of(context);
    final format = QuoinFormat.of(context);
    final material = gain.washSale != null && !isDeferralMinor(gain);
    final result = format.signedMoney(gain.realizedPnL);
    final name = report.nameOf(gain.instrumentId);
    final instrument = report.instruments[gain.instrumentId];
    Widget icon() => instrumentMark(
      type: instrument?.type ?? '',
      name: name,
      kind: instrument?.exposureKind,
    );
    final open = onOpenInstrument;
    return SaleRow(
      leading: icon(),
      name: name,
      when: format.date(gain.ts, report.zone),
      tag: material
          ? l10n.taxRepurchaseTag
          : gain.unlistedNotice != null
          ? l10n.taxNoticeTag
          : null,
      result: result.text,
      sign: result.sign,
      note: material && gain.computablePnL.compareTo(gain.realizedPnL) != 0
          ? (
              label: l10n.taxCountsLabel,
              value: format.signedMoney(gain.computablePnL).text,
            )
          : null,
      onTap: () => showTaxSaleSheet(
        context,
        gain: gain,
        name: name,
        type: instrument?.type ?? '',
        year: view.year,
        zone: report.zone,
        territory: view.result.territory,
        today: report.today,
        icon: icon(),
        onOpenInstrument: open == null || instrument == null
            ? null
            : () => open(gain.instrumentId),
      ),
    );
  }
}

String deferredText(AppLocalizations l10n, QuoinFormat format, Money value) =>
    isBelowCent(value)
    ? belowCentText(l10n, format)
    : format.signedMoney(value).text;

bool hasIncome(TaxYearView view) =>
    view.savingsIncome.count > 0 || !view.savingsIncome.pool.finalNet.isZero;

/// The year's paragraphs that explain rather than state, for the «how it
/// is worked out» sheet.
List<String> taxYearNotes(
  AppLocalizations l10n,
  QuoinFormat format,
  RealizedReport report,
  TaxYearView view,
) {
  final territory = view.result.territory;
  final crosses = poolsCross(territory);
  final costUpdate = view.costUpdate;
  final scale = view.scale;
  final income = view.savingsIncome;
  final exemptLimit = territoryRules(territory).dividendExemption?.limit;
  return [
    crosses ? l10n.taxPoolsComun : l10n.taxPools,
    if (costUpdate != null)
      switch (costUpdate.source) {
        final source? => l10n.taxCostUpdate(citationText(l10n, format, source)),
        null => l10n.taxCostUpdateMissing(costUpdate.saleYear),
      },
    if (scale != null && view.scaleInherited)
      l10n.taxScaleInForce(scale.year, taxTerritoryName(l10n, territory)),
    l10n.taxWithheldNote,
    if (view.result.pending.isNotEmpty) l10n.taxPendingBody,
    if (hasIncome(view)) ...[
      crosses ? l10n.taxIncomeBodyComun : l10n.taxIncomeBody,
      if (income.exemptSource != null && exemptLimit != null)
        l10n.taxExemptNote(
          format.plain.money(Money.parse(exemptLimit), decimals: 0),
        ),
      if (view.year == report.currentYear) l10n.taxDecemberInterest,
    ],
    if (view.inKindIncome.count > 0) l10n.taxInKindBody,
  ];
}
