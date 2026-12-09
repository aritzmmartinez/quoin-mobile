import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:quoin_core/quoin_core.dart' show tick, uuidV4;

import 'package:quoin/src/features/portfolio/data/database/quoin_database.steps.dart';

part 'quoin_database.g.dart';

@DriftDatabase(include: {'schema.drift'})
class QuoinDatabase extends _$QuoinDatabase {
  QuoinDatabase(super.executor);

  QuoinDatabase.open() : super(driftDatabase(name: 'quoin'));

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        '''INSERT INTO "Settings" ("id", "residence") VALUES (1, 'bizkaia')''',
      );
      await _createDevice();
    },
    onUpgrade: stepByStep(
      from1To2: _addSync,
      from2To3: _movePrices,
      from3To4: _markLedger,
      from4To5: _optionalThesis,
    ),
    beforeOpen: (details) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<void> _addSync(Migrator m, Schema2 schema) async {
    final instrument = schema.instrument;
    for (final column in [
      instrument.quoteSymbolHlc,
      instrument.exposureHlc,
      instrument.terHlc,
      instrument.hedgedToBaseHlc,
      instrument.thesisHlc,
    ]) {
      await m.addColumn(instrument, column);
    }
    await m.addColumn(schema.settings, schema.settings.residenceHlc);
    for (final entity in <DatabaseSchemaEntity>[
      schema.etfHolding,
      schema.etfHoldingInstrumentIdIdentityKey,
      schema.etfHoldingInstrumentIdIdx,
      schema.etfHoldingBlock,
      schema.portfolioTarget,
      schema.portfolioTargetActiveFromKey,
      schema.portfolioTargetLine,
      schema.portfolioTargetLineTargetIdIdx,
      schema.portfolioTargetLineTargetIdInstrumentIdKey,
      schema.securityIdentity,
      schema.securityIdentityCanonicalIdIdx,
      schema.syncDevice,
      schema.syncPeer,
      schema.syncTombstone,
    ]) {
      await m.create(entity);
    }
    await _createDevice();
  }

  Future<String> stamp(int nowMs) => transaction(() async {
    final device = await select(syncDevice).getSingle();
    final hlc = tick(device.lastHlc, nowMs, device.deviceId);
    await update(syncDevice).write(SyncDeviceCompanion(lastHlc: Value(hlc)));
    return hlc;
  });

  Future<void> _movePrices(Migrator m, Schema3 schema) =>
      m.deleteTable('PriceSnapshot');

  Future<void> _markLedger(Migrator m, Schema4 schema) =>
      m.addColumn(schema.ledgerEntry, schema.ledgerEntry.hlc);

  // As Quoin's 20261205090000_instrument_thesis_nullable: alterTable would
  // rebuild the table from the live schema, so the column is copied aside,
  // dropped and added again, and lands after thesisHlc as in a new database.
  // drift runs onUpgrade outside any transaction; a failure after the DROP
  // would leave the values only in thesisPrev.
  Future<void> _optionalThesis(Migrator m, Schema5 schema) =>
      transaction(() async {
        for (final sql in [
          'ALTER TABLE "Instrument" ADD COLUMN "thesisPrev" TEXT',
          'UPDATE "Instrument" SET "thesisPrev" = "thesis"',
          'ALTER TABLE "Instrument" DROP COLUMN "thesis"',
          '''ALTER TABLE "Instrument" ADD COLUMN "thesis" TEXT CHECK ("thesis" IN ('CORE', 'CONVICTION', 'TACTICAL'))''',
          'UPDATE "Instrument" SET "thesis" = "thesisPrev"',
          'ALTER TABLE "Instrument" DROP COLUMN "thesisPrev"',
        ]) {
          await customStatement(sql);
        }
      });

  Future<void> _createDevice() => customStatement(
    'INSERT INTO "SyncDevice" ("id", "deviceId") VALUES (1, ?)',
    [uuidV4()],
  );
}
