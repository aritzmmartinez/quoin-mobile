import 'package:quoin_core/quoin_core.dart';

class PortfolioChart {
  const PortfolioChart({
    required this.series,
    required this.value,
    required this.invested,
    required this.today,
    required this.unrealizedPnL,
    required this.returnPct,
    required this.returns,
  }) : assert(value.length == invested.length);

  final List<InvestedVsValuePoint> series;
  final List<DayValue> value;
  final List<DayValue> invested;
  final String today;
  final Money unrealizedPnL;
  final Dec? returnPct;
  final PortfolioReturns returns;

  static const ranges = [
    ChartRange.month,
    ChartRange.halfYear,
    ChartRange.year,
    ChartRange.max,
  ];

  List<ChartRange> get available => [
    for (final range in rangesOf(value, today))
      if (ranges.contains(range)) range,
  ];

  RangeChange change(ChartRange range, DateTime now) => computeHeroChange(
    range,
    filterByRange(series, range, now),
    unrealizedPnL: unrealizedPnL,
    returnPct: returnPct,
  );
}
