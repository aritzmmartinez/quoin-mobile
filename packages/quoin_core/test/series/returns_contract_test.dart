import 'package:quoin_core/quoin_core.dart';
import 'package:test/test.dart';

import '../support/ledger_rows.dart';

const ranges = {
  '1m': ChartRange.month,
  '6m': ChartRange.halfYear,
  '1y': ChartRange.year,
  'all': ChartRange.max,
};

Dec? rateOf(Object? text) => text == null ? null : Dec.parse(text as String);

Json periodJson(PeriodReturns p) => {
      'since': p.since,
      'annualized': p.annualized,
      'twr': {
        'cumulative': p.twr.cumulative?.text,
        'annual': p.twr.annual?.text
      },
      'mwr': {
        'annual': p.mwr.annual?.text,
        'cumulative': p.mwr.cumulative?.text
      },
    };

Json changeJson(RangeChange c) => {
      'abs': c.abs?.toString(),
      'pct': c.pct?.text,
    };

Json pointJson(InvestedVsValuePoint p) => {
      't': p.t,
      'invested': '${p.invested}',
      'value': '${p.value}',
    };

Json evaluate(Json input) {
  switch (input['kind']) {
    case 'instrument':
      final events = eventsOf(input);
      final r = computeReturns(
        events,
        input['instrumentId'] as String,
        switch (input['currentPrice']) {
          final String price => Money.parse(price),
          _ => null,
        },
        DateTime.parse(input['now'] as String),
      );
      return {
        'returns': {
          'twr': r.twr?.text,
          'mwr': r.mwr?.text,
          'period': periodJson(r.period),
          'totalInvested': '${r.totalInvested}',
          'buyCount': r.buyCount,
          'avgBuyAmount': '${r.avgBuyAmount}',
        },
        'totalContributed': '${computeTotalContributed(events)}',
      };
    case 'portfolio':
      final events = eventsOf(input);
      final series = [
        for (final p in (input['valueSeries'] as List<dynamic>).cast<Json>())
          InvestedVsValuePoint(
            p['t'] as int,
            Money.parse(p['invested'] as String),
            Money.parse(p['value'] as String),
          ),
      ];
      final r = computePortfolioReturns(events, series);
      final range = ranges[input['range']]!;
      final ranged = filterByRange(
        series,
        range,
        DateTime.parse(input['now'] as String),
      );
      final summary = input['summary'] as Json;
      return {
        'twr': [
          for (final row in explainPortfolioTwr(events, series))
            {
              'from': row.from,
              'to': row.to,
              'startValue': '${row.startValue}',
              'flow': '${row.flow}',
              'endValue': '${row.endValue}',
              'ratio': row.ratio?.toString(),
            },
        ],
        'returns': {
          'twr': r.twr?.text,
          'mwr': r.mwr?.text,
          'period': periodJson(r.period),
        },
        'totalContributed': '${computeTotalContributed(events)}',
        'rangeSeries': [for (final p in ranged) pointJson(p)],
        'rangeChange': changeJson(computeRangeChange(ranged)),
        'heroChange': changeJson(
          computeHeroChange(
            range,
            ranged,
            unrealizedPnL: Money.parse(summary['unrealizedPnL'] as String),
            returnPct: rateOf(summary['returnPct']),
          ),
        ),
      };
    case 'xirr':
      return {
        'rate': fixedRate(
          xirr([
            for (final f in (input['flows'] as List<dynamic>).cast<Json>())
              (t: f['t'] as int, amount: (f['amount'] as num).toDouble()),
          ]),
        )?.text,
      };
    case 'period':
      return periodJson(
        periodReturns(
          rateOf(input['twr']),
          rateOf(input['mwr']),
          input['since'] as int?,
          input['to'] as int,
        ),
      );
  }
  throw ArgumentError(input['kind']);
}

void main() {
  group('returns contract', () {
    for (final c in contractCases('returns')) {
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
