import 'package:drift/drift.dart' show TableInfo;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quoin/src/app/app.dart';
import 'package:quoin/src/app/router.dart';
import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/import/data/datasources/ecb_remote_datasource.dart';
import 'package:quoin/src/features/import/data/datasources/import_local_datasource.dart';
import 'package:quoin/src/features/portfolio/data/database/prices_database.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:quoin/src/features/portfolio/data/datasources/portfolio_local_datasource.dart';
import 'package:quoin/src/features/portfolio/data/repositories/portfolio_repository_impl.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_ledger.dart';
import 'package:quoin/src/features/sync/data/datasources/sync_local_datasource.dart';
import 'package:quoin/src/features/sync/domain/entities/pairing.dart';
import 'package:quoin/src/features/sync/domain/entities/sync_outcome.dart';
import 'package:quoin/src/features/sync/domain/usecases/sync_now.dart';
import 'package:quoin/src/features/sync/presentation/providers/sync_providers.dart';
import 'package:quoin/src/features/tax/domain/usecases/realized_report_of.dart';
import 'package:quoin_core/quoin_core.dart';

import '../../helpers.dart';

const _fund = 'IE00QSAMPLE1';
const _mark = '001761599940000-0000-dev-x';

Future<Map<String, Object?>> _exported(QuoinDatabase db) async =>
    (await SyncLocalDataSource(db).state()).toJson()
      ..remove('deviceId')
      ..remove('peers');

class _NeverSyncs implements SyncNow {
  var calls = 0;

  @override
  Future<Result<SyncPass>> call({
    Map<String, Resolutions> resolutions = const {},
    Set<String> confirm = const {},
    bool onlyConfirmed = false,
    PcSearch search = PcSearch.off,
    void Function(Set<String>)? onSearch,
    void Function(Set<String>)? onAnswered,
  }) async {
    calls += 1;
    return const Ok(SyncPass(pcs: []));
  }
}

void main() {
  group('loaded any day', () {
    for (final at in [
      '2027-01-01T09:00:00Z',
      '2026-12-31T23:30:00Z',
      '2027-01-30T09:00:00Z',
      '2027-01-31T09:00:00Z',
      '2027-04-10T09:00:00Z',
      '2027-04-11T09:00:00Z',
      '2027-12-31T09:00:00Z',
    ]) {
      test('$at: Fiscal opens on a year with a deferred loss', () async {
        final now = DateTime.parse(at);
        final db = memoryDatabase();
        final prices = memoryPrices();
        addTearDown(db.close);
        addTearDown(prices.close);
        final store = PortfolioLocalDataSource(db, prices, now: () => now);
        await store.loadSample(now, spanishSampleNames);

        final ledger =
            (await PortfolioRepositoryImpl(store).load())
                as Ok<PortfolioLedger>;
        final report = realizedReportOf(ledger.value, now);
        final year = report.defaultYear!;

        expect(year, fiscalYearOf(now, 'Europe/Madrid'));
        expect(
          sumDec(
            taxYearOf(
              report.history,
              year,
            ).gains.map((g) => g.nonComputable.amount.abs()),
          ),
          greaterThan(Dec.zero),
        );
      });
    }
  });

  group('the store', () {
    late QuoinDatabase db;
    late PricesDatabase prices;
    late PortfolioLocalDataSource store;

    setUp(() {
      db = memoryDatabase();
      prices = memoryPrices();
      store = PortfolioLocalDataSource(db, prices, now: () => testNow);
    });
    tearDown(() async {
      await db.close();
      await prices.close();
    });

    test('once loaded, used and deleted, the sample leaves what a new '
        'database exports', () async {
      final fresh = memoryDatabase();
      addTearDown(fresh.close);
      final device = await db.select(db.syncDevice).getSingle();
      await db.customStatement(
        'INSERT INTO "SyncPeer" ("deviceId", "seen") VALUES (?, ?)',
        ['dev-pc', _mark],
      );

      await store.loadSample(testNow, spanishSampleNames);
      expect(await store.renameSample((i) => i.name), isTrue);
      await store.setExposure(_fund, 'COMMODITY', null);
      final issued = (await db.select(db.syncDevice).getSingle()).lastHlc;
      expect(issued, isNotNull);
      for (final sql in [
        'INSERT INTO "PortfolioTarget" ("id", "name", "createdAt") '
            "VALUES ('t', 'Plan', '2026-10-30T10:00:00.000Z')",
        'INSERT INTO "PortfolioTargetLine" VALUES '
            "('l', 't', '$_fund', '100')",
        'INSERT INTO "EtfHoldingBlock" ("instrumentId", "asOf", "hlc") '
            "VALUES ('$_fund', '2026-10-01', '$_mark')",
        'INSERT INTO "EtfHolding" VALUES '
            "('h', '$_fund', 'x', 'NAME', 'X', '1', "
            "'2026-10-30T10:00:00.000Z')",
        'INSERT INTO "SyncTombstone" VALUES '
            "('PortfolioTarget', '$sampleMarker-t', '$_mark')",
        'INSERT INTO "SecurityIdentity" VALUES ('
            "'x', 'NAME', '$_fund', 'RESOLVED', 'TEST', "
            "'2026-10-30T10:00:00.000Z', NULL)",
        'INSERT INTO "FxRate" VALUES '
            "('r', 'EUR', 'USD', '2026-10-01', '1.1', 'ECB', "
            "'2026-10-30T10:00:00.000Z')",
      ]) {
        await db.customStatement(sql);
      }
      await prices.customStatement(
        "INSERT INTO \"PriceSeries\" VALUES ('$_fund', '1')",
      );
      await prices.customStatement(
        "INSERT INTO \"KrakenSeries\" VALUES ('QSAMPLECOIN', 'X/EUR')",
      );

      await store.clearSample();

      expect(await _exported(db), await _exported(fresh));
      const kept = {'Settings', 'SyncDevice', 'SyncPeer'};
      for (final TableInfo(:actualTableName) in [
        ...db.allTables,
        ...prices.allTables,
      ]) {
        if (kept.contains(actualTableName)) continue;
        final from =
            db.allTables.any((t) => t.actualTableName == actualTableName)
            ? db
            : prices;
        expect(
          await from.customSelect('SELECT * FROM "$actualTableName"').get(),
          isEmpty,
          reason: actualTableName,
        );
      }
      final after = await db.select(db.syncDevice).getSingle();
      expect(after.deviceId, device.deviceId);
      expect(after.lastHlc, issued, reason: 'an issued mark never comes back');
      expect((await db.select(db.syncPeer).getSingle()).seen, _mark);
    });

    test('what the user imported is neither replaced nor deleted', () async {
      final batch = planIngest(
        Broker.tradeRepublic,
        'datetime,category,type,asset_class,name,symbol,shares,price,amount,'
        'fee,tax,currency,transaction_id\n'
        '2026-03-02T09:00:00Z,TRADING,BUY,FUND,Test Fund,XX00TEST0001,'
        '1,10,-10,,,EUR,TEST-1',
        const IngestContext(zone: 'Europe/Madrid'),
      );
      await ImportLocalDataSource(db).write(batch, testNow);
      final before = await _exported(db);
      expect(before['ledger'], hasLength(1));

      await expectLater(
        store.loadSample(testNow, spanishSampleNames),
        throwsA(isA<StorageException>()),
      );
      await store.clearSample();
      expect(await _exported(db), before);
    });
  });

  testWidgets('the empty home offers the sample, and home deletes it', (
    tester,
  ) async {
    final asked = <Uri>[];
    await pumpApp(
      tester,
      prefs: {'locale': 'es'},
      overrides: [
        httpClientProvider.overrideWithValue(
          MockClient((request) async {
            asked.add(request.url);
            throw http.ClientException('offline');
          }),
        ),
      ],
    );
    final offer = find.text('Probar con una cartera de ejemplo');
    await tester.ensureVisible(offer);
    await tester.tap(offer);
    await tester.pumpAndSettle();
    expect(asked.single.path, contains('D.USD.EUR'));

    final notice = find.text('Estás viendo una cartera de ejemplo');
    expect(notice, findsOneWidget);
    await tester.tap(notice);
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 7));
    expect(offer, findsOneWidget);
    expect(notice, findsNothing);
  });

  testWidgets('importing waits until the sample is deleted', (tester) async {
    await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(QuoinApp)),
    );
    container.read(routerProvider).push<void>(Routes.import).ignore();
    await tester.pumpAndSettle();
    expect(find.text('Borra antes la cartera de ejemplo'), findsOneWidget);
    expect(find.text('Continuar'), findsNothing);

    await tester.tap(find.text('Borrar la cartera de ejemplo'));
    await tester.pumpAndSettle(const Duration(seconds: 7));
    expect(find.text('Borra antes la cartera de ejemplo'), findsNothing);
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('with a paired PC, opening is silent, and a pull and «Sync now» '
      'offer to delete the sample', (tester) async {
    final syncs = _NeverSyncs();
    await pumpApp(
      tester,
      prefs: {'locale': 'es'},
      sample: true,
      overrides: [
        syncNowProvider.overrideWithValue(syncs),
        pairingsProvider.overrideWith(
          (ref) async => Ok(
            Pairings(
              pcs: [
                Pairing(
                  endpoint: const SyncEndpoint(
                    host: 'pc.test',
                    port: 1,
                    sha256: 'aa',
                  ),
                  token: 't',
                  pcName: 'PC',
                  pairedAt: DateTime.utc(2026),
                  confirmed: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
    const why =
        'La cartera de ejemplo no se sincroniza. Bórrala para sincronizar '
        'la tuya.';
    expect(syncs.calls, 0);
    expect(find.text(why), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(QuoinApp)),
    );
    expect(container.read(syncControllerProvider).failure, isNull);

    await tester.fling(verticalLists.first, const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(why), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Borrar'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 7));

    container.read(routerProvider).push<void>(Routes.sync).ignore();
    await tester.pumpAndSettle();
    expect(find.text(why), findsOneWidget);
    expect(syncs.calls, 0);
    await tester.tap(find.text('Borrar la cartera de ejemplo'));
    await tester.pumpAndSettle(const Duration(seconds: 7));
    expect(syncs.calls, 1);
  });
}
