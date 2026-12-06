import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/features/portfolio/domain/entities/movement.dart';
import 'package:quoin_core/quoin_core.dart';

Movement _row(String type, String ts, String? amount, {String? swap}) =>
    Movement(
      id: '$type$ts',
      ts: DateTime.parse(ts),
      type: type,
      inKind: false,
      swapRoute: swap,
      instrumentId: null,
      instrumentName: null,
      quantity: null,
      amount: amount == null ? null : Money.parse(amount),
      currency: 'EUR',
      converted: false,
    );

void main() {
  test('the year sums what came in, went out and was paid, by local day', () {
    final cash = yearCashOf(
      [
        _row('DEPOSIT', '2026-03-01T10:00:00Z', '500'),
        _row('DEPOSIT', '2025-12-31T23:30:00Z', '100'),
        _row('WITHDRAWAL', '2026-04-01T10:00:00Z', '-80'),
        _row('DIVIDEND', '2026-05-01T10:00:00Z', '12.5'),
        _row('INTEREST', '2026-06-01T10:00:00Z', '1.25'),
        _row('BUY', '2026-06-02T10:00:00Z', '-300'),
        _row('DEPOSIT', '2026-06-03T10:00:00Z', null),
      ],
      2026,
      'Europe/Madrid',
    );
    // 23:30 UTC on 31 Dec is already 2026 in Madrid.
    expect(cash.deposited, Money.parse('600'));
    expect(cash.withdrawn, Money.parse('80'));
    expect(cash.income, Money.parse('13.75'));
  });
}
