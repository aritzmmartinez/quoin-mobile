import 'dart:async';

import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_chart.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_ledger.dart';
import 'package:quoin/src/features/portfolio/domain/repositories/portfolio_repository.dart';

typedef Background = Future<R> Function<R>(FutureOr<R> Function() work);

class LoadPriceHistories {
  const LoadPriceHistories(this._repository);

  final PortfolioRepository _repository;

  Future<Result<Map<String, List<PriceSnapshot>>>> call(
    PortfolioLedger ledger,
  ) => _repository.priceHistories([for (final i in ledger.instruments) i.id]);
}

PortfolioChart? portfolioChartOf(
  PortfolioLedger ledger,
  Map<String, List<PriceSnapshot>> histories,
  DateTime now,
) {
  final jurisdiction = jurisdictionOf(ledger.residence);
  final zone = jurisdiction.zone;
  final book = rateBookFrom(ledger.rates);
  final positions = computePositions(ledger.events, jurisdiction);
  final prices = pricesInBase(ledger.latestPrices, book, now, zone).prices;
  final marketValues = computeMarketValues(positions, prices);
  final summary = computePortfolioSummary(positions, marketValues);
  final unpriced = {
    for (final p in positions)
      if (p.isOpen && marketValues[p.instrumentId]?.marketValue == null)
        p.instrumentId,
  };
  final included = [
    for (final e in ledger.events)
      if (!unpriced.contains(e.instrumentId)) e,
  ];

  final series = computePortfolioInvestedVsValueSeries([
    for (final p in positions)
      if (!unpriced.contains(p.instrumentId))
        computeInvestedVsValueSeries(
          included,
          p.instrumentId,
          [
            for (final s in historyInBase(
              histories[p.instrumentId] ?? const [],
              book,
              zone,
            ).history)
              (asOf: s.asOf, price: s.price),
          ],
          prices[p.instrumentId]?.price,
          now,
          jurisdiction,
        ),
  ]);

  final byDay = <String, InvestedVsValuePoint>{};
  for (final point in series) {
    byDay[dayOf(
          DateTime.fromMillisecondsSinceEpoch(point.t, isUtc: true),
          zone,
        )] =
        point;
  }
  if (byDay.length < 2) return null;
  return PortfolioChart(
    series: series,
    value: [
      for (final MapEntry(:key, :value) in byDay.entries)
        DayValue(key, value.value.amount),
    ],
    invested: [
      for (final MapEntry(:key, :value) in byDay.entries)
        DayValue(key, value.invested.amount),
    ],
    today: today(zone, now),
    unrealizedPnL: summary.unrealizedPnL,
    returnPct: summary.returnPct,
    returns: computePortfolioReturns(included, series),
  );
}
