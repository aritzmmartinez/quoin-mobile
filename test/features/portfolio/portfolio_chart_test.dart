import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_ledger.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/get_portfolio_overview.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/portfolio_chart_of.dart';
import 'package:quoin_core/quoin_core.dart';

const _fund = 'XX00TFUND001';
const _bond = 'XX00TBOND001';

TradeEvent _buy(String id, String ts, String gross) => TradeEvent(
  id: 'buy-$id',
  ts: DateTime.parse(ts),
  type: TradeType.buy,
  instrumentId: id,
  quantity: Dec.parse('10'),
  price: Money.parse(gross).divideBy(Dec.parse('10')),
  grossAmount: Money.parse(gross),
  fees: Money.zero,
  currency: 'EUR',
  account: 'test',
  source: 'TEST',
);

PriceSnapshot _close(String id, String ts, String price) => PriceSnapshot(
  instrumentId: id,
  price: Money.parse(price),
  currency: 'EUR',
  asOf: DateTime.parse(ts),
);

PortfolioLedger _ledger(Map<String, PriceSnapshot> latest) => PortfolioLedger(
  residence: Residence.bizkaia,
  instruments: const [
    Instrument(id: _fund, name: 'Fondo Prueba', type: 'ETF'),
    Instrument(id: _bond, name: 'Bono Prueba', type: 'ETF'),
  ],
  events: [
    _buy(_fund, '2026-03-02T10:00:00Z', '1000'),
    _buy(_bond, '2026-03-03T10:00:00Z', '500'),
  ],
  latestPrices: latest,
  rates: const [],
);

void main() {
  final now = DateTime.utc(2026, 4, 1, 12);

  test('the chart has a close a day, value over invested, and leaves an '
      'unpriced position out of both lines', () {
    final chart = portfolioChartOf(
      _ledger({_fund: _close(_fund, '2026-04-01T09:00:00Z', '110')}),
      {
        _fund: [_close(_fund, '2026-03-16T16:00:00Z', '105')],
      },
      now,
    )!;

    expect(chart.value.map((p) => p.day), [
      '2026-03-02',
      '2026-03-16',
      '2026-04-01',
    ]);
    expect(chart.value.map((p) => '${p.value}'), ['1000', '1050', '1100']);
    expect(chart.invested.map((p) => '${p.value}'), ['1000', '1000', '1000']);
    final all = chart.change(ChartRange.max, now);
    expect('${all.abs}', '100');
    final month = chart.change(ChartRange.month, now);
    expect('${month.abs}', '50', reason: 'from the close of 16 March');
  });

  test('the allocation counts a position with no price at its cost and says '
      'how many', () {
    final overview = overviewOf(
      _ledger({_fund: _close(_fund, '2026-04-01T09:00:00Z', '110')}),
      now,
    );
    expect(overview.allocationAtCost, 1);
    expect(
      {for (final s in overview.allocation) '${s.value}'},
      {'1600'},
      reason: 'both are funds: 1100 at price, 500 at cost',
    );

    final none = overviewOf(_ledger(const {}), now);
    expect(none.allocationAtCost, 2);
    expect(none.allocation.single.value, Money.parse('1500'));
  });
}
