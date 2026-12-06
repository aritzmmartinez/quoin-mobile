import '../decimal/dec.dart';
import '../domain/ledger.dart';
import '../domain/residence.dart';
import '../fx/to_base.dart';
import '../money/money.dart';
import '../sort.dart';
import '../swap/values.dart';

final class CostBasisPoint {
  const CostBasisPoint({
    required this.ts,
    required this.side,
    required this.tradePrice,
    required this.tradeQuantity,
    required this.quantityAfter,
    required this.avgCostAfter,
    required this.investedAfter,
  });

  final DateTime ts;
  final TradeType side;
  final Money tradePrice;
  final Dec tradeQuantity;
  final Dec quantityAfter;
  final Money avgCostAfter;
  final Money investedAfter;
}

List<CostBasisPoint> computeCostBasisTimeline(
  List<LedgerEvent> events,
  String instrumentId,
  Jurisdiction jurisdiction,
) {
  final all = bookable(events).whereType<TradeEvent>().toList();
  final amountsOf = tradeAmounts(all, jurisdiction);
  final trades = stableSorted(
    all.where((t) => t.instrumentId == instrumentId),
    compareTrades,
  );

  var quantity = Dec.zero;
  var costBasis = Money.zero;
  return [
    for (final trade in trades)
      () {
        final amounts = amountsOf(trade);
        final tradePrice = trade.quantity.isZero
            ? Money.zero
            : amounts.gross.divideBy(trade.quantity);
        if (trade.type == TradeType.buy) {
          costBasis = costBasis.add(amounts.gross).add(amounts.fees);
          quantity = quantity + trade.quantity;
        } else {
          final average =
              quantity.isZero ? Money.zero : costBasis.divideBy(quantity);
          costBasis = costBasis.subtract(average.scaleBy(trade.quantity));
          quantity = quantity - trade.quantity;
          if (quantity.isZero) costBasis = Money.zero;
        }
        return CostBasisPoint(
          ts: trade.ts,
          side: trade.type,
          tradePrice: tradePrice,
          tradeQuantity: trade.quantity,
          quantityAfter: quantity,
          avgCostAfter:
              quantity.isZero ? Money.zero : costBasis.divideBy(quantity),
          investedAfter: costBasis,
        );
      }(),
  ];
}

final class InvestedVsValuePoint {
  const InvestedVsValuePoint(this.t, this.invested, this.value);

  final int t;
  final Money invested;
  final Money value;
}

typedef PricePoint = ({DateTime asOf, Money price});

List<InvestedVsValuePoint> computeInvestedVsValueSeries(
  List<LedgerEvent> events,
  String instrumentId,
  List<PricePoint> priceHistory,
  Money? currentPrice,
  DateTime now,
  Jurisdiction jurisdiction,
) {
  final timeline = computeCostBasisTimeline(events, instrumentId, jurisdiction);
  if (timeline.isEmpty) return [];

  final marks = <_Mark>[
    for (final p in timeline)
      _Mark(
        p.ts.millisecondsSinceEpoch,
        p.tradePrice,
        quantity: p.quantityAfter,
        invested: p.investedAfter,
      ),
  ];
  final first = marks.first.t;
  for (final s in priceHistory) {
    final t = s.asOf.millisecondsSinceEpoch;
    if (t >= first) marks.add(_Mark(t, s.price));
  }
  if (currentPrice != null) {
    marks.add(_Mark(now.millisecondsSinceEpoch, currentPrice));
  }

  var quantity = Dec.zero;
  var invested = Money.zero;
  return [
    for (final mark in stableSorted(marks, (a, b) {
      final byTime = a.t.compareTo(b.t);
      if (byTime != 0) return byTime;
      return (a.trade ? 0 : 1).compareTo(b.trade ? 0 : 1);
    }))
      () {
        if (mark.trade) {
          quantity = mark.quantity!;
          invested = mark.invested!;
        }
        return InvestedVsValuePoint(
          mark.t,
          invested,
          mark.price.scaleBy(quantity),
        );
      }(),
  ];
}

final class _Mark {
  _Mark(this.t, this.price, {this.quantity, this.invested});

  final int t;
  final Money price;
  final Dec? quantity;
  final Money? invested;

  bool get trade => quantity != null;
}

List<InvestedVsValuePoint> computePortfolioInvestedVsValueSeries(
  List<List<InvestedVsValuePoint>> seriesByInstrument,
) {
  final instants = <int>{
    for (final series in seriesByInstrument)
      for (final point in series) point.t,
  }.toList()
    ..sort();
  final sorted = [
    for (final series in seriesByInstrument) sortByTime(series),
  ];
  final cursors = List.filled(sorted.length, 0);
  final carried = List<InvestedVsValuePoint?>.filled(sorted.length, null);

  return [
    for (final t in instants)
      () {
        var invested = Money.zero;
        var value = Money.zero;
        for (final (i, series) in sorted.indexed) {
          while (cursors[i] < series.length && series[cursors[i]].t <= t) {
            carried[i] = series[cursors[i]];
            cursors[i] += 1;
          }
          final point = carried[i];
          if (point == null) continue;
          invested = invested.add(point.invested);
          value = value.add(point.value);
        }
        return InvestedVsValuePoint(t, invested, value);
      }(),
  ];
}

List<InvestedVsValuePoint> sortByTime(List<InvestedVsValuePoint> points) =>
    stableSorted(points, (a, b) => a.t.compareTo(b.t));
