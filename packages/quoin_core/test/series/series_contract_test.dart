import 'package:quoin_core/quoin_core.dart';
import 'package:test/test.dart';

import '../support/ledger_rows.dart';

PriceSnapshot quoteOf(Json q, {String source = 'YAHOO'}) => PriceSnapshot(
      instrumentId: q['instrumentId'] as String,
      price: Money.parse(q['price'] as String),
      currency: q['currency'] as String,
      asOf: DateTime.parse(q['asOf'] as String),
      source: source,
    );

Json quoteJson(PriceSnapshot p, {bool source = false}) => {
      'instrumentId': p.instrumentId,
      'price': '${p.price}',
      'currency': p.currency,
      'asOf': p.asOf.toUtc().toIso8601String(),
      if (source) 'source': p.source,
    };

Json pointJson(InvestedVsValuePoint p) => {
      't': p.t,
      'invested': '${p.invested}',
      'value': '${p.value}',
    };

RateBook ratesOf(Json input) => rateBookFrom([
      for (final r in (input['rates'] as List<dynamic>).cast<Json>())
        FxRate(
          source: r['source'] as String,
          base: r['base'] as String,
          quote: r['quote'] as String,
          day: r['day'] as String,
          rate: Dec.parse(r['rate'] as String),
        ),
    ]);

Json evaluate(Json input) {
  final jurisdiction = jurisdictionOf(
    Residence.values.byName(input['residence'] as String),
  );
  final events = eventsOf(input);
  final book = ratesOf(input);
  final now = DateTime.parse(input['now'] as String);
  final current = pricesInBase(
    {
      for (final q in (input['currentPrices'] as List<dynamic>).cast<Json>())
        q['instrumentId'] as String: quoteOf(q),
    },
    book,
    now,
    jurisdiction.zone,
  );
  final ids = {
    for (final t in stableSorted(
      events.whereType<TradeEvent>(),
      compareTrades,
    ))
      t.instrumentId,
  };
  final histories = (input['histories'] as List<dynamic>).cast<Json>();

  final instruments = <String, Json>{};
  final series = <List<InvestedVsValuePoint>>[];
  for (final id in ids) {
    final inBase = historyInBase(
      [
        for (final q in histories)
          if (q['instrumentId'] == id) quoteOf(q, source: 'TEST'),
      ],
      book,
      jurisdiction.zone,
    );
    final line = computeInvestedVsValueSeries(
      events,
      id,
      [for (final s in inBase.history) (asOf: s.asOf, price: s.price)],
      current.prices[id]?.price,
      now,
      jurisdiction,
    );
    series.add(line);
    instruments[id] = {
      'historyInBase': {
        'history': [
          for (final s in inBase.history) quoteJson(s, source: true),
        ],
        'unrated': inBase.unrated,
      },
      'timeline': [
        for (final p in computeCostBasisTimeline(events, id, jurisdiction))
          {
            'ts': p.ts.toUtc().toIso8601String(),
            'side': p.side == TradeType.buy ? 'BUY' : 'SELL',
            'tradePrice': '${p.tradePrice}',
            'tradeQuantity': '${p.tradeQuantity}',
            'quantityAfter': '${p.quantityAfter}',
            'avgCostAfter': '${p.avgCostAfter}',
            'investedAfter': '${p.investedAfter}',
          },
      ],
      'series': [for (final p in line) pointJson(p)],
    };
  }

  return {
    'currentInBase': {
      'prices': current.prices.map((id, p) => MapEntry(id, quoteJson(p))),
      'unrated': current.unrated,
    },
    'instruments': instruments,
    'portfolio': [
      for (final p in computePortfolioInvestedVsValueSeries(series))
        pointJson(p),
    ],
  };
}

void main() {
  group('series contract', () {
    for (final c in contractCases('series')) {
      group(c['name'] as String, () {
        final actual = evaluate(c);
        final expected = c['expect'] as Json;
        for (final step in expected.keys) {
          test(step, () => expect(actual[step], expected[step]));
        }
        final figures = byHandFigures(c);
        if (figures.isNotEmpty) {
          test('agrees with the figures worked out by hand', () {
            for (final MapEntry(:key, :value) in figures.entries) {
              expect(at(actual, key), value, reason: key);
            }
          });
        }
      });
    }
  });
}
