import 'dart:math' as math;

import '../decimal/dec.dart';
import '../domain/ledger.dart';
import '../fx/to_base.dart';
import '../money/money.dart';
import '../sort.dart';
import 'chart_range.dart';
import 'value_series.dart';
import 'xirr.dart';

final class PeriodReturn {
  const PeriodReturn({required this.annual, required this.cumulative});

  final Dec? annual;
  final Dec? cumulative;
}

final class PeriodReturns {
  const PeriodReturns({
    required this.since,
    required this.annualized,
    required this.twr,
    required this.mwr,
  });

  final int? since;
  final bool annualized;
  final PeriodReturn twr;
  final PeriodReturn mwr;
}

Dec? _growth(Dec? rate, double exponent) {
  if (rate == null || !exponent.isFinite) return null;
  final base = rate + Dec.one;
  if (base <= Dec.zero) return null;
  return fixedRate(math.pow(base.toDouble(), exponent) - 1);
}

PeriodReturns periodReturns(Dec? twr, Dec? mwr, int? since, int to) {
  final years = since == null ? 0.0 : (to - since) / yearMs;
  return PeriodReturns(
    since: since,
    annualized: since != null && to - since >= yearMs,
    twr: PeriodReturn(
      cumulative: twr,
      annual: years > 0 ? _growth(twr, 1 / years) : null,
    ),
    mwr: PeriodReturn(
      annual: mwr,
      cumulative: years > 0 ? _growth(mwr, years) : null,
    ),
  );
}

Money computeTotalContributed(List<LedgerEvent> events) {
  var total = Money.zero;
  for (final e in bookable(events)) {
    if (e is! TradeEvent || e.type != TradeType.buy) continue;
    if (isInKind(e) || isSwapLeg(e)) continue;
    total = total.add(baseOf(e, e.grossAmount)).add(baseOf(e, e.fees));
  }
  return total;
}

final class ReturnsSummary {
  const ReturnsSummary({
    required this.twr,
    required this.mwr,
    required this.period,
    required this.totalInvested,
    required this.buyCount,
    required this.avgBuyAmount,
  });

  final Dec? twr;
  final Dec? mwr;
  final PeriodReturns period;
  final Money totalInvested;
  final int buyCount;
  final Money avgBuyAmount;
}

Dec _base(TradeEvent trade, Money amount) => baseOf(trade, amount).amount;

ReturnsSummary computeReturns(
  List<LedgerEvent> events,
  String instrumentId,
  Money? currentPrice,
  DateTime now,
) {
  final trades = stableSorted(
    bookable(events).whereType<TradeEvent>().where(
          (t) => t.instrumentId == instrumentId,
        ),
    compareTrades,
  );
  final buys = [
    for (final t in trades)
      if (t.type == TradeType.buy && !isInKind(t) && !isSwapLeg(t)) t,
  ];
  var totalInvested = Dec.zero;
  for (final b in buys) {
    totalInvested = totalInvested + _base(b, b.grossAmount) + _base(b, b.fees);
  }
  final avgBuyAmount = buys.isEmpty
      ? Dec.zero
      : totalInvested.dividedBy(Dec.fromInt(buys.length));

  var quantity = Dec.zero;
  for (final t in trades) {
    quantity =
        t.type == TradeType.buy ? quantity + t.quantity : quantity - t.quantity;
  }

  Dec? twr;
  Dec? mwr;
  if (trades.isNotEmpty && (currentPrice != null || quantity.isZero)) {
    final price = currentPrice?.amount ?? Dec.zero;
    final marks = [
      for (final t in trades)
        (
          t: t.ts.millisecondsSinceEpoch,
          price: t.quantity.isZero
              ? Dec.zero
              : _base(t, t.grossAmount).dividedBy(t.quantity),
        ),
      (t: now.millisecondsSinceEpoch, price: price),
    ];

    var factor = Dec.one;
    var held = Dec.zero;
    var next = 0;
    for (var i = 0; i < marks.length - 1; i += 1) {
      if (next < trades.length &&
          marks[i].t == trades[next].ts.millisecondsSinceEpoch) {
        final trade = trades[next];
        held = trade.type == TradeType.buy
            ? held + trade.quantity
            : held - trade.quantity;
        next += 1;
      }
      final from = marks[i].price;
      if (held > Dec.zero && from > Dec.zero) {
        factor = factor * marks[i + 1].price.dividedBy(from);
      }
    }
    twr = _fixed(factor - Dec.one);

    final flows = <CashFlow>[
      for (final t in trades)
        if (!isInKind(t))
          (
            t: t.ts.millisecondsSinceEpoch,
            amount: t.type == TradeType.buy
                ? -(_base(t, t.grossAmount) + _base(t, t.fees)).toDouble()
                : (_base(t, t.grossAmount) - _base(t, t.fees)).toDouble(),
          ),
    ];
    final terminal = (price * quantity).toDouble();
    if (terminal != 0) {
      flows.add((t: now.millisecondsSinceEpoch, amount: terminal));
    }
    mwr = fixedRate(xirr(flows));
  }

  return ReturnsSummary(
    twr: twr,
    mwr: mwr,
    period: periodReturns(
      twr,
      mwr,
      trades.firstOrNull?.ts.millisecondsSinceEpoch,
      now.millisecondsSinceEpoch,
    ),
    totalInvested: Money.of(totalInvested),
    buyCount: buys.length,
    avgBuyAmount: Money.of(avgBuyAmount),
  );
}

Dec _fixed(Dec value) => Dec.parse(value.toFixed(6));

final class PortfolioReturns {
  const PortfolioReturns({
    required this.twr,
    required this.mwr,
    required this.period,
  });

  final Dec? twr;
  final Dec? mwr;
  final PeriodReturns period;
}

typedef _Flow = ({int t, Dec gross, Dec net, bool inKind});

List<_Flow> _portfolioFlows(List<LedgerEvent> events) => [
      for (final t in stableSorted(
        bookable(events).whereType<TradeEvent>().where((t) => !isSwapLeg(t)),
        compareTrades,
      ))
        () {
          final gross = _base(t, t.grossAmount);
          final fees = _base(t, t.fees);
          final at = t.ts.millisecondsSinceEpoch;
          return t.type == TradeType.buy
              ? (t: at, gross: gross, net: -(gross + fees), inKind: isInKind(t))
              : (t: at, gross: -gross, net: gross - fees, inKind: isInKind(t));
        }(),
    ];

PortfolioReturns computePortfolioReturns(
  List<LedgerEvent> events,
  List<InvestedVsValuePoint> valueSeries,
) {
  final points = sortByTime(valueSeries);
  final flows = _portfolioFlows(events);
  if (points.isEmpty || flows.isEmpty) {
    return PortfolioReturns(
      twr: null,
      mwr: null,
      period: periodReturns(null, null, null, 0),
    );
  }
  final last = points.last;
  final twr = _linkTwr(explainPortfolioTwr(events, points));
  final cash = <CashFlow>[
    for (final f in flows)
      if (!f.inKind) (t: f.t, amount: f.net.toDouble()),
    if (!last.value.isZero) (t: last.t, amount: last.value.toDouble()),
  ];
  final mwr = fixedRate(xirr(cash));
  return PortfolioReturns(
    twr: twr,
    mwr: mwr,
    period: periodReturns(twr, mwr, flows.first.t, last.t),
  );
}

final class TwrSubPeriod {
  const TwrSubPeriod({
    required this.from,
    required this.to,
    required this.startValue,
    required this.flow,
    required this.endValue,
    required this.ratio,
  });

  final int from;
  final int to;
  final Money startValue;
  final Dec flow;
  final Money endValue;
  final Dec? ratio;
}

List<TwrSubPeriod> explainPortfolioTwr(
  List<LedgerEvent> events,
  List<InvestedVsValuePoint> valueSeries,
) {
  final points = sortByTime(valueSeries);
  final flows = _portfolioFlows(events);
  final rows = <TwrSubPeriod>[];
  var cursor = 0;
  for (var i = 0; i < points.length - 1; i += 1) {
    final from = points[i];
    final to = points[i + 1];
    var flow = Dec.zero;
    while (cursor < flows.length && flows[cursor].t <= from.t) {
      cursor += 1;
    }
    var ahead = cursor;
    while (ahead < flows.length && flows[ahead].t <= to.t) {
      flow = flow + flows[ahead].gross;
      ahead += 1;
    }
    cursor = ahead;
    final start = from.value.amount;
    rows.add(
      TwrSubPeriod(
        from: from.t,
        to: to.t,
        startValue: from.value,
        flow: flow,
        endValue: to.value,
        ratio: start <= Dec.zero
            ? null
            : (to.value.amount - flow).dividedBy(start),
      ),
    );
  }
  return rows;
}

Dec? _linkTwr(List<TwrSubPeriod> rows) {
  var factor = Dec.one;
  var linked = false;
  for (final row in rows) {
    final ratio = row.ratio;
    if (ratio == null) continue;
    if (ratio <= Dec.zero) return null;
    factor = factor * ratio;
    linked = true;
  }
  return linked ? _fixed(factor - Dec.one) : null;
}

List<InvestedVsValuePoint> filterByRange(
  List<InvestedVsValuePoint> points,
  ChartRange range,
  DateTime now,
) {
  final days = range.days;
  if (days == null) return [...points];
  final cutoff = now.millisecondsSinceEpoch - days * 24 * 60 * 60 * 1000;
  return [
    for (final p in points)
      if (p.t >= cutoff) p,
  ];
}

typedef RangeChange = ({Money? abs, Dec? pct});

RangeChange computeRangeChange(List<InvestedVsValuePoint> series) {
  if (series.length < 2) return (abs: null, pct: null);
  final first = series.first;
  final last = series.last;
  final abs = last.value
      .subtract(last.invested)
      .subtract(first.value.subtract(first.invested));
  return (
    abs: abs,
    pct: last.invested.isZero
        ? null
        : _fixed(abs.amount.dividedBy(last.invested.amount)),
  );
}

RangeChange computeHeroChange(
  ChartRange range,
  List<InvestedVsValuePoint> series, {
  required Money unrealizedPnL,
  required Dec? returnPct,
}) =>
    range == ChartRange.max
        ? (abs: unrealizedPnL, pct: returnPct)
        : computeRangeChange(series);
