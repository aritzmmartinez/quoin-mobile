import 'package:quoin_core/quoin_core.dart';
import 'package:test/test.dart';

const settings = {'residence': 'bizkaia', 'residenceHlc': null};

Map<String, Object?> deposit(String source, String id, String amount) => {
      'source': source,
      'externalId': id,
      'ts': '2026-01-05T09:00:00.000Z',
      'type': 'DEPOSIT',
      'grossAmount': amount,
      'currency': 'EUR',
      'account': 'test',
    };

SyncState local(List<Map<String, Object?>> ledger) => SyncState.fromJson({
      'deviceId': 'phone',
      'settings': settings,
      'ledger': ledger,
    });

Exchange incoming(List<Map<String, Object?>> ledger) => parseExchange({
      'schemaVersion': syncSchemaVersion,
      'deviceName': 'PC L',
      'deviceId': 'pc',
      'exportHlc': '000001767600000-0000-pc',
      'settings': settings,
      'ledger': ledger,
    });

void main() {
  group('liveResolutions', () {
    final mine = local([
      deposit('TR_CSV', 'd-1', '100'),
      deposit('TR_CSV', 'd-2', '50'),
    ]);
    final theirs = incoming([
      deposit('TR_CSV', 'd-1', '100'),
      deposit('TR_CSV', 'd-2', '55'),
    ]);

    test('drops a choice for an operation no longer set aside', () {
      final chosen = {
        'ledger:TR_CSV::d-1': Resolution.take,
        'ledger:TR_CSV::d-2': Resolution.keep,
      };
      expect(
        () => merge(mine, theirs, chosen),
        throwsA(isA<UnknownResolution>()),
      );
      final live = liveResolutions(mine, theirs, chosen);
      expect(live, {'ledger:TR_CSV::d-2': Resolution.keep});
      final plan = merge(mine, theirs, live);
      expect(plan.setAside, isEmpty);
      expect(
        [for (final r in plan.apply.restamp) restampKey(r)],
        ['ledger:TR_CSV::d-2'],
      );
    });

    test('counts as replaced only what changes here; each choice as settled',
        () {
      final mine = local([
        deposit('TR_CSV', 'd-1', '100'),
        deposit('TR_CSV', 'd-2', '50'),
      ]);
      final theirs = incoming([
        deposit('TR_CSV', 'd-1', '105'),
        deposit('TR_CSV', 'd-2', '55'),
      ]);
      final chosen = {
        'ledger:TR_CSV::d-1': Resolution.take,
        'ledger:TR_CSV::d-2': Resolution.keep,
      };
      final plan = merge(mine, theirs, chosen);
      final detail = syncDetail(plan, mine, theirs, resolutions: chosen);

      expect(detail.replaced, 1);
      expect(planCounts(plan, mine).replaced, 1);
      expect(
        [for (final r in detail.resolved.items) (r.kind, r.resolution)],
        [
          (ResolvedKind.ledger, Resolution.take),
          (ResolvedKind.ledger, Resolution.keep),
        ],
      );
    });

    test('leaves every other resolution as it came', () {
      final chosen = {'settings:residence': Resolution.keep};
      expect(identical(liveResolutions(mine, theirs, chosen), chosen), isTrue);
    });
  });

  test("a set-aside operation gathers its rows with both sides' versions", () {
    final mine = local([
      deposit('KRAKEN_CSV', 'R2', '2.10'),
      deposit('KRAKEN_CSV', 'R2:income', '1.05'),
    ]);
    final theirs = incoming([
      deposit('KRAKEN_CSV', 'R2', '2.12'),
      deposit('KRAKEN_CSV', 'R2:income', '1.06'),
    ]);
    final plan = merge(mine, theirs);
    final [operation] = setAsideOperations(plan, mine, theirs);
    expect(operation.operation, 'KRAKEN_CSV::R2');
    expect(operation.resolutionKey, 'ledger:KRAKEN_CSV::R2');
    expect(operation.instrument, isNull);
    expect([
      for (final r in operation.rows) r.local.key
    ], [
      'KRAKEN_CSV::R2',
      'KRAKEN_CSV::R2:income',
    ]);
    expect(
      [
        for (final r in operation.rows)
          (r.local.grossAmount, r.incoming.grossAmount)
      ],
      [('2.10', '2.12'), ('1.05', '1.06')],
    );
    expect(operation.rows.first.fields, ['grossAmount']);
  });
}
