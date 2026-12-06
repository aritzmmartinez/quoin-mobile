// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = QuoinDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  final at = DateTime.utc(2026, 1, 5, 9);
  const v1Instrument = v1.InstrumentData(
    id: 'XX00TEST0001',
    name: 'Test World ETF',
    type: 'ETF',
    exposureKind: 'EQUITY_FUND',
    ter: '0.0022',
    hedgedToBase: 0,
    thesis: 'CORE',
    createdAt: '2026-01-02T09:00:00.000Z',
  );
  final v1Entry = v1.LedgerEntryData(
    id: 'row-1',
    ts: at.toIso8601String(),
    type: 'BUY',
    instrumentId: 'XX00TEST0001',
    quantity: '1.50',
    price: '100.10',
    grossAmount: '150.150',
    fees: '0',
    taxWithheld: '0',
    currency: 'EUR',
    fxSource: 'IDENTITY',
    funding: 'CASH',
    account: 'trade-republic',
    source: 'TR_CSV',
    externalId: 't-1',
    createdAt: at.toIso8601String(),
  );
  const v1Rate = v1.FxRateData(
    id: 'fx-1',
    base: 'EUR',
    quote: 'USD',
    day: '2026-01-05',
    rate: '1.0350',
    source: 'ECB',
    createdAt: '2026-01-05T16:00:00.000Z',
  );
  const v1Price = v1.PriceSnapshotData(
    id: 'price-1',
    instrumentId: 'XX00TEST0001',
    price: '101.20',
    currency: 'EUR',
    asOf: '2026-01-05T17:30:00.000Z',
    source: 'MANUAL',
    createdAt: '2026-01-05T17:30:00.000Z',
  );

  // v3 drops PriceSnapshot without copying it: prices are a cache the PC
  // sends again on the next sync, kept in PricesDatabase.
  Future<bool> hasPriceSnapshot(GeneratedDatabase db) async =>
      (await db
              .customSelect(
                "SELECT 1 FROM sqlite_master WHERE type = 'table' "
                "AND name = 'PriceSnapshot'",
              )
              .get())
          .isNotEmpty;

  test('v1 to v2 keeps every row, its text and no mark', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: QuoinDatabase.new,
      createItems: (batch, oldDb) {
        batch
          ..insert(oldDb.instrument, v1Instrument)
          ..insert(oldDb.ledgerEntry, v1Entry)
          ..insert(
            oldDb.settings,
            const v1.SettingsData(id: 1, residence: 'bizkaia'),
          );
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.instrument).get(), [
          v2.InstrumentData.fromJson(v1Instrument.toJson()),
        ]);
        expect(await newDb.select(newDb.ledgerEntry).get(), [
          v2.LedgerEntryData.fromJson(v1Entry.toJson()),
        ]);
        expect(await newDb.select(newDb.settings).get(), [
          const v2.SettingsData(id: 1, residence: 'bizkaia'),
        ]);
        final device = await newDb.select(newDb.syncDevice).getSingle();
        expect(device.id, 1);
        expect(device.deviceId, matches(RegExp(r'^[0-9a-f-]{36}$')));
        expect(device.lastHlc, isNull);
        expect(await newDb.select(newDb.syncPeer).get(), isEmpty);
      },
    );
  });

  test('v1 to v3 keeps the portfolio and drops the prices', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 3,
      createOld: v1.DatabaseAtV1.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: QuoinDatabase.new,
      createItems: (batch, oldDb) {
        batch
          ..insert(oldDb.instrument, v1Instrument)
          ..insert(oldDb.ledgerEntry, v1Entry)
          ..insert(oldDb.fxRate, v1Rate)
          ..insert(oldDb.priceSnapshot, v1Price)
          ..insert(
            oldDb.settings,
            const v1.SettingsData(id: 1, residence: 'bizkaia'),
          );
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.instrument).get(), [
          v3.InstrumentData.fromJson(v1Instrument.toJson()),
        ]);
        expect(await newDb.select(newDb.ledgerEntry).get(), [
          v3.LedgerEntryData.fromJson(v1Entry.toJson()),
        ]);
        expect(await newDb.select(newDb.fxRate).get(), [
          v3.FxRateData.fromJson(v1Rate.toJson()),
        ]);
        expect(await newDb.select(newDb.settings).get(), [
          const v3.SettingsData(id: 1, residence: 'bizkaia'),
        ]);
        final device = await newDb.select(newDb.syncDevice).getSingle();
        expect(device.deviceId, matches(RegExp(r'^[0-9a-f-]{36}$')));
        expect(device.lastHlc, isNull);
        expect(await hasPriceSnapshot(newDb), isFalse);
      },
    );
  });

  test(
    'v2 to v3 keeps the portfolio and sync state, drops the prices',
    () async {
      final instrument = v2.InstrumentData.fromJson({
        ...v1Instrument.toJson(),
        'terHlc': '0000000001736067600000:0000:device-a',
      });
      final entry = v2.LedgerEntryData.fromJson(v1Entry.toJson());
      final rate = v2.FxRateData.fromJson(v1Rate.toJson());
      const settings = v2.SettingsData(
        id: 1,
        residence: 'bizkaia',
        residenceHlc: '0000000001736067600000:0001:device-a',
      );
      const device = v2.SyncDeviceData(
        id: 1,
        deviceId: '00000000-0000-4000-8000-000000000001',
        name: 'Phone',
        lastHlc: '0000000001736067600000:0001:device-a',
      );
      const peer = v2.SyncPeerData(
        deviceId: '00000000-0000-4000-8000-000000000002',
        name: 'PC',
        seen: '0000000001736067600000:0000:device-b',
        lastSyncedAt: '2026-01-05T09:00:00.000Z',
      );
      const tombstone = v2.SyncTombstoneData(
        entity: 'LedgerEntry',
        key: 'row-0',
        hlc: '0000000001736067600000:0000:device-a',
      );

      await verifier.testWithDataIntegrity(
        oldVersion: 2,
        newVersion: 3,
        createOld: v2.DatabaseAtV2.new,
        createNew: v3.DatabaseAtV3.new,
        openTestedDatabase: QuoinDatabase.new,
        createItems: (batch, oldDb) {
          batch
            ..insert(oldDb.instrument, instrument)
            ..insert(oldDb.ledgerEntry, entry)
            ..insert(oldDb.fxRate, rate)
            ..insert(
              oldDb.priceSnapshot,
              v2.PriceSnapshotData.fromJson(v1Price.toJson()),
            )
            ..insert(oldDb.settings, settings)
            ..insert(oldDb.syncDevice, device)
            ..insert(oldDb.syncPeer, peer)
            ..insert(oldDb.syncTombstone, tombstone);
        },
        validateItems: (newDb) async {
          expect(await newDb.select(newDb.instrument).get(), [
            v3.InstrumentData.fromJson(instrument.toJson()),
          ]);
          expect(await newDb.select(newDb.ledgerEntry).get(), [
            v3.LedgerEntryData.fromJson(entry.toJson()),
          ]);
          expect(await newDb.select(newDb.fxRate).get(), [
            v3.FxRateData.fromJson(rate.toJson()),
          ]);
          expect(await newDb.select(newDb.settings).get(), [
            v3.SettingsData.fromJson(settings.toJson()),
          ]);
          expect(await newDb.select(newDb.syncDevice).get(), [
            v3.SyncDeviceData.fromJson(device.toJson()),
          ]);
          expect(await newDb.select(newDb.syncPeer).get(), [
            v3.SyncPeerData.fromJson(peer.toJson()),
          ]);
          expect(await newDb.select(newDb.syncTombstone).get(), [
            v3.SyncTombstoneData.fromJson(tombstone.toJson()),
          ]);
          expect(await hasPriceSnapshot(newDb), isFalse);
        },
      );
    },
  );

  test('v3 to v4 keeps every row as it was, the ledger with no mark, and '
      'its checks', () async {
    v3.LedgerEntryData entry(
      String id, {
      String type = 'BUY',
      String? instrumentId = 'XX00TEST0001',
      String? quantity = '1.50',
      String? price = '100.10',
      String grossAmount = '150.150',
      String taxWithheld = '0',
      String funding = 'CASH',
      String source = 'TR_CSV',
      String? linkId,
      String? note,
    }) => v3.LedgerEntryData(
      id: 'row-$id',
      ts: at.toIso8601String(),
      type: type,
      instrumentId: instrumentId,
      quantity: quantity,
      price: price,
      grossAmount: grossAmount,
      fees: '0',
      taxWithheld: taxWithheld,
      currency: 'EUR',
      fxSource: 'IDENTITY',
      originalAmount: grossAmount,
      originalCurrency: 'EUR',
      linkId: linkId,
      linkKind: linkId == null ? null : 'swap',
      funding: funding,
      account: source == 'TR_CSV' ? 'trade-republic' : 'kraken',
      source: source,
      externalId: id,
      note: note,
      createdAt: at.toIso8601String(),
    );
    v3.LedgerEntryData cash(
      String id,
      String grossAmount, {
      String type = 'INTEREST',
      String taxWithheld = '0',
      String source = 'TR_CSV',
    }) => entry(
      id,
      type: type,
      instrumentId: null,
      quantity: null,
      price: null,
      grossAmount: grossAmount,
      taxWithheld: taxWithheld,
      source: source,
    );

    final instruments = [
      v3.InstrumentData.fromJson({
        ...v1Instrument.toJson(),
        'terHlc': '001736067600000-0000-device-a',
      }),
      v3.InstrumentData.fromJson({
        ...v1Instrument.toJson(),
        'id': 'XX00TESTCOIN',
        'name': 'Test Coin',
        'type': 'CRYPTO',
        'exposureKind': null,
      }),
    ];
    const coin = 'XX00TESTCOIN';
    final ledger = [
      entry('t-1'),
      entry('t-2', funding: 'IN_KIND'),
      cash('i-0', '4.20'),
      cash('i-1', '4.20', taxWithheld: '0.80'),
      entry(
        'S1:sell',
        type: 'SELL',
        instrumentId: coin,
        source: 'KRAKEN_CSV',
        linkId: 'S1',
      ),
      entry('S1:buy', instrumentId: coin, source: 'KRAKEN_CSV', linkId: 'S1'),
      entry(
        'R2',
        instrumentId: coin,
        source: 'KRAKEN_CSV',
        funding: 'IN_KIND',
        note: 'reward',
      ),
      cash('R2:income', '1.05', type: 'DEPOSIT', source: 'KRAKEN_CSV'),
    ];
    const settings = v3.SettingsData(
      id: 1,
      residence: 'bizkaia',
      residenceHlc: '001736067600000-0001-device-a',
    );
    const device = v3.SyncDeviceData(
      id: 1,
      deviceId: '00000000-0000-4000-8000-000000000001',
      name: 'Phone',
      lastHlc: '001736067600000-0001-device-a',
    );
    const peer = v3.SyncPeerData(
      deviceId: '00000000-0000-4000-8000-000000000002',
      name: 'PC',
      seen: '001736067600000-0000-device-b',
      lastSyncedAt: '2026-01-05T09:00:00.000Z',
    );
    const tombstone = v3.SyncTombstoneData(
      entity: 'PortfolioTarget',
      key: 'target-0',
      hlc: '001736067600000-0000-device-a',
    );
    const target = v3.PortfolioTargetData(
      id: 'target-1',
      name: 'Test plan',
      createdAt: '2026-01-02T09:00:00.000Z',
      activeFrom: '2026-01-01',
    );
    const line = v3.PortfolioTargetLineData(
      id: 'line-1',
      targetId: 'target-1',
      instrumentId: 'XX00TEST0001',
      monthlyAmount: '100',
    );
    const block = v3.EtfHoldingBlockData(
      instrumentId: 'XX00TEST0001',
      asOf: '2026-01-02',
      asOfInferred: 0,
      hlc: '001736067600000-0000-device-b',
    );
    const holding = v3.EtfHoldingData(
      id: 'holding-1',
      instrumentId: 'XX00TEST0001',
      identity: 'XX00TESTHOLD',
      identityKind: 'ISIN',
      name: 'Test Holding',
      weight: '0.5',
      createdAt: '2026-01-02T09:00:00.000Z',
    );
    const identity = v3.SecurityIdentityData(
      identity: 'XX00TESTHOLD',
      identityKind: 'ISIN',
      status: 'unresolved',
      source: 'test',
      resolvedAt: '2026-01-02T09:00:00.000Z',
    );

    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: QuoinDatabase.new,
      createItems: (batch, oldDb) {
        batch
          ..insertAll(oldDb.instrument, instruments)
          ..insertAll(oldDb.ledgerEntry, ledger)
          ..insert(oldDb.fxRate, v3.FxRateData.fromJson(v1Rate.toJson()))
          ..insert(oldDb.settings, settings)
          ..insert(oldDb.syncDevice, device)
          ..insert(oldDb.syncPeer, peer)
          ..insert(oldDb.syncTombstone, tombstone)
          ..insert(oldDb.portfolioTarget, target)
          ..insert(oldDb.portfolioTargetLine, line)
          ..insert(oldDb.etfHoldingBlock, block)
          ..insert(oldDb.etfHolding, holding)
          ..insert(oldDb.securityIdentity, identity);
      },
      validateItems: (newDb) async {
        Future<List<Map<String, Object?>>> rows<T extends DataClass>(
          TableInfo<Table, T> table,
        ) async => [
          for (final row in await newDb.select(table).get()) row.toJson(),
        ];
        List<Map<String, Object?>> json(Iterable<DataClass> rows) => [
          for (final row in rows) row.toJson(),
        ];

        final byId = [...ledger]..sort((a, b) => a.id.compareTo(b.id));
        final migrated = await rows(newDb.ledgerEntry)
          ..sort((a, b) => (a['id']! as String).compareTo(b['id']! as String));
        expect(migrated, [
          for (final row in byId) {...row.toJson(), 'hlc': null},
        ]);
        expect(await rows(newDb.instrument), json(instruments));
        expect(await rows(newDb.settings), json([settings]));
        expect(await rows(newDb.syncDevice), json([device]));
        expect(await rows(newDb.syncPeer), json([peer]));
        expect(await rows(newDb.syncTombstone), json([tombstone]));
        expect(await rows(newDb.portfolioTarget), json([target]));
        expect(await rows(newDb.portfolioTargetLine), json([line]));
        expect(await rows(newDb.etfHoldingBlock), json([block]));
        expect(await rows(newDb.etfHolding), json([holding]));
        expect(await rows(newDb.securityIdentity), json([identity]));

        // The checks live in the table: ADD COLUMN must leave them there.
        for (final column in ['funding', 'type', 'fxSource']) {
          await expectLater(
            newDb.customStatement(
              'UPDATE "LedgerEntry" SET "$column" = ? WHERE "id" = ?',
              ['BAD', 'row-t-1'],
            ),
            throwsA(anything),
            reason: column,
          );
        }
      },
    );
  });

  group('v4 to v5', () {
    final instruments = [
      v4.InstrumentData.fromJson({
        ...v1Instrument.toJson(),
        'thesisHlc': '001736067600000-0000-device-a',
      }),
      v4.InstrumentData.fromJson({
        ...v1Instrument.toJson(),
        'id': 'XX00TEST0002',
        'thesis': 'CONVICTION',
      }),
      v4.InstrumentData.fromJson({
        ...v1Instrument.toJson(),
        'id': 'XX00TEST0003',
        'thesis': 'TACTICAL',
        'terHlc': '001736067600000-0001-device-b',
        'thesisHlc': '001736067600000-0002-device-b',
      }),
    ];

    test('keeps every thesis and mark, puts the thesis last as in a new '
        'database, lets it be null and keeps its check', () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 4,
        newVersion: 5,
        createOld: v4.DatabaseAtV4.new,
        createNew: v5.DatabaseAtV5.new,
        openTestedDatabase: QuoinDatabase.new,
        createItems: (batch, oldDb) =>
            batch.insertAll(oldDb.instrument, instruments),
        validateItems: (newDb) async {
          expect(
            [
              for (final row in await newDb.select(newDb.instrument).get())
                row.toJson(),
            ],
            [for (final row in instruments) row.toJson()],
          );

          final fresh = QuoinDatabase(NativeDatabase.memory());
          final freshColumns = [
            for (final row
                in await fresh
                    .customSelect('PRAGMA table_info("Instrument")')
                    .get())
              row.read<String>('name'),
          ];
          await fresh.close();
          final migratedColumns = [
            for (final row
                in await newDb
                    .customSelect('PRAGMA table_info("Instrument")')
                    .get())
              row.read<String>('name'),
          ];
          expect(migratedColumns, freshColumns);
          expect(migratedColumns.last, 'thesis');

          await newDb.customStatement(
            'UPDATE "Instrument" SET "thesis" = NULL WHERE "id" = ?',
            ['XX00TEST0002'],
          );
          await expectLater(
            newDb.customStatement(
              'UPDATE "Instrument" SET "thesis" = ? WHERE "id" = ?',
              ['SPECULATIVE', 'XX00TEST0001'],
            ),
            throwsA(anything),
          );
        },
      );
    });

    test('a failure halfway leaves the table as it was', () async {
      final schema = await verifier.schemaAt(4);
      final raw = schema.rawDatabase;
      List<String> columns() => [
        for (final row in raw.select('PRAGMA table_info("Instrument")'))
          row['name'] as String,
      ];
      final before = columns();
      // A value the check refuses makes the copy back fail after the DROP.
      raw
        ..execute('PRAGMA ignore_check_constraints = ON')
        ..execute(
          'INSERT INTO "Instrument" ("id", "name", "type", "thesis", '
          '"thesisHlc", "createdAt") VALUES (?, ?, ?, ?, ?, ?)',
          [
            'XX00TEST0001',
            'Test World ETF',
            'ETF',
            'SPECULATIVE',
            '001736067600000-0000-device-a',
            '2026-01-02T09:00:00.000Z',
          ],
        )
        ..execute('PRAGMA ignore_check_constraints = OFF');

      final db = QuoinDatabase(schema.newConnection());
      await expectLater(
        db.customSelect('SELECT 1').get(),
        throwsA(isA<SqliteException>()),
      );
      await db.close();

      expect(columns(), before);
      expect(raw.select('PRAGMA user_version').single.values.single, 4);
      expect(
        raw.select('SELECT "thesis", "thesisHlc" FROM "Instrument"').single,
        {'thesis': 'SPECULATIVE', 'thesisHlc': '001736067600000-0000-device-a'},
      );
    });
  });
}
