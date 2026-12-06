import 'package:flutter/material.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_chart.dart';
import 'package:quoin/src/ui/atoms/display_figure.dart';
import 'package:quoin/src/ui/atoms/quoin_section_label.dart';
import 'package:quoin/src/ui/molecules/quoin_segmented.dart';
import 'package:quoin/src/ui/molecules/stat_columns.dart';
import 'package:quoin/src/ui/organisms/quoin_line_chart.dart';

class PortfolioChartSection extends StatefulWidget {
  const PortfolioChartSection({
    super.key,
    required this.summary,
    required this.chart,
    required this.now,
    this.links,
  });

  final PortfolioSummary summary;
  final PortfolioChart? chart;
  final DateTime now;
  final Widget? links;

  @override
  State<PortfolioChartSection> createState() => _PortfolioChartSectionState();
}

class _PortfolioChartSectionState extends State<PortfolioChartSection> {
  var _range = ChartRange.max;
  int? _scrub;

  @override
  void didUpdateWidget(PortfolioChartSection old) {
    super.didUpdateWidget(old);
    final available = widget.chart?.available ?? const [];
    if (!available.contains(_range)) _range = ChartRange.max;
    if (!identical(old.chart, widget.chart)) _scrub = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = QuoinFormat.of(context);
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final chart = widget.chart;
    final summary = widget.summary;
    final window = chart == null
        ? null
        : cutRange(chart.value, _range, chart.today) ??
              cutRange(chart.value, ChartRange.max, chart.today);
    final invested = chart == null || window == null
        ? null
        : chart.invested.sublist(chart.value.length - window.points.length);
    final at = _scrub;
    final scrubbed = window != null && at != null;

    final change =
        chart?.change(_range, widget.now) ??
        (abs: summary.unrealizedPnL, pct: summary.returnPct);
    final gain = format.signedMoney(change.abs ?? Money.zero);
    final since = _range == ChartRange.max
        ? l10n.homeSinceStart
        : l10n.homeInRange(l10n.homeRange(_range.name));
    final tone = switch (gain.sign) {
      > 0 => c.positive,
      < 0 => c.negative,
      _ => c.text,
    };

    final returns = chart?.returns.period;
    final annual = returns?.annualized ?? false;
    final twr = annual ? returns?.twr.annual : returns?.twr.cumulative;
    final mwr = annual ? returns?.mwr.annual : returns?.mwr.cumulative;
    final stats = [
      (l10n.homeCost, format.money(summary.pricedCost)),
      if (twr != null) (l10n.homeTwr('$annual'), format.percent(twr)),
      if (mwr != null) (l10n.homeMwr('$annual'), format.percent(mwr)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.homeTotal, style: type.secondary.copyWith(color: c.muted)),
        const SizedBox(height: QuoinSpace.row),
        DisplayFigure(
          format.money(
            scrubbed ? Money.of(window.points[at].value) : summary.totalValue,
          ),
        ),
        const SizedBox(height: QuoinSpace.row),
        if (scrubbed)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: format.money(Money.of(invested![at].value)),
                  semanticsLabel: spoken(
                    context,
                    format.money(Money.of(invested[at].value)),
                  ),
                  style: type.row.mono.copyWith(color: c.text),
                ),
                TextSpan(
                  text:
                      ' ${l10n.homeInvested.toLowerCase()} · '
                      '${format.day(CalendarDate.parse(window.points[at].day))}',
                ),
              ],
            ),
            style: type.row.copyWith(color: c.muted),
          )
        else if (change.abs != null)
          Wrap(
            spacing: QuoinSpace.s,
            runSpacing: QuoinSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                gain.text,
                semanticsLabel: spoken(context, gain.text),
                style: type.row.mono.copyWith(color: tone),
              ),
              if (change.pct case final pct?)
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: tone.withValues(alpha: 0.12),
                    shape: const StadiumBorder(),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: QuoinSpace.xxs,
                    ),
                    child: Text(
                      format.percent(pct, signed: true),
                      style: type.secondary.mono.copyWith(color: tone),
                    ),
                  ),
                ),
              Text(since, style: type.row.copyWith(color: c.muted)),
            ],
          ),
        const SizedBox(height: QuoinSpace.gutter),
        StatColumns(
          stats: [
            for (final (label, value) in stats)
              (label: label, value: value, sign: 0),
          ],
        ),
        if (widget.links case final links?) ...[
          const SizedBox(height: QuoinSpace.section),
          links,
        ],
        if (chart != null && window != null && invested != null) ...[
          QuoinSectionLabel.heading(l10n.homeEvolution),
          ExcludeSemantics(
            child: Row(
              spacing: QuoinSpace.card,
              children: [
                _Legend(
                  label: l10n.homeValue,
                  painter: _LineSample(c.accent, dashed: false),
                ),
                _Legend(
                  label: l10n.homeInvested,
                  painter: _LineSample(c.faint, dashed: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: QuoinSpace.m),
          QuoinLineChart(
            points: window.points,
            secondary: invested,
            height: 180,
            showExtremes: !format.hidden,
            semanticLabel: spoken(
              context,
              l10n.homeChartLabel(
                l10n.chartPeriod(_range.name),
                format.money(Money.of(window.first.value)),
                format.money(Money.of(window.last.value)),
              ),
            ),
            formatValue: (value) => format.money(Money.of(value), decimals: 0),
            onScrub: (point) => setState(
              () => _scrub = point == null
                  ? null
                  : window.points.indexWhere((p) => p.day == point.day),
            ),
          ),
          if (chart.available.length > 1) ...[
            const SizedBox(height: QuoinSpace.m),
            QuoinSegmented<ChartRange>(
              segments: [
                for (final range in chart.available)
                  (range, l10n.homeRange(range.name)),
              ],
              selected: _range,
              onChanged: (range) => setState(() {
                _range = range;
                _scrub = null;
              }),
            ),
          ],
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.label, required this.painter});

  final String label;
  final CustomPainter painter;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: QuoinSpace.tight,
      children: [
        CustomPaint(size: const Size(14, 2), painter: painter),
        Text(
          label,
          style: QuoinType.of(context).small
              .copyWith(color: QuoinColors.of(context).muted),
        ),
      ],
    );
  }
}

class _LineSample extends CustomPainter {
  const _LineSample(this.color, {required this.dashed});

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, y), Offset(x + 3, y), paint);
    }
  }

  @override
  bool shouldRepaint(_LineSample old) =>
      old.color != color || old.dashed != dashed;
}
