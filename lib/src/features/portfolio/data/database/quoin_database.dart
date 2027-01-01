import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quoin_core/quoin_core.dart' show tick, uuidV4;

import 'package:quoin/src/features/portfolio/data/database/quoin_database.steps.dart';

part 'quoin_database.g.dart';

@DriftDatabase(include: {'schema.drift'})
class QuoinDatabase extends _$QuoinDatabase {
  QuoinDatabase(super.executor) : _start = null;

  QuoinDatabase._open(_ConnectionStart start)
    : _start = start,
      super(
        driftDatabase(
          name: 'quoin',
          native: DriftNativeOptions(databaseDirectory: start.directory),
        ),
      );

  factory QuoinDatabase.open() => QuoinDatabase._open(_ConnectionStart());

  final _ConnectionStart? _start;

  /// drift's close throws the error of an opening that failed. When it failed
  /// before drift started its isolate there is no connection to close, so that
  /// is not a failed close and another may be opened. From then on the isolate
  /// may be alive, and the error stands.
  @override
  Future<void> close() async {
    try {
      await super.close();
    } on Object {
      if (_start?.reached ?? true) rethrow;
    }
  }

  @override
  int get schemaVersion => 5;

  /// drift runs these outside any transaction. Without one, a step that stops
  /// halfway leaves its changes under the old version, and every later opening
  /// fails repeating them. The version is saved inside too, and by hand: on
  /// creating, drift does it after beforeOpen; on upgrading, it ignores the
  /// error if it cannot.
  ///
  /// beforeOpen stays outside: SQLite ignores foreign_keys in a transaction.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => transaction(() async {
      await m.createAll();
      await customStatement(
        '''INSERT INTO "Settings" ("id", "residence") VALUES (1, 'bizkaia')''',
      );
      await _createDevice();
      await _saveVersion(schemaVersion);
    }),
    onUpgrade: (m, from, to) => transaction(() async {
      await _upgrade(m, from, to);
      await _saveVersion(to);
    }),
    beforeOpen: (details) => customStatement('PRAGMA foreign_keys = ON'),
  );

  late final _upgrade = stepByStep(
    from1To2: _addSync,
    from2To3: _movePrices,
    from3To4: _markLedger,
    from4To5: _optionalThesis,
  );

  Future<void> _saveVersion(int version) =>
      customStatement('PRAGMA user_version = $version');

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
  // Between the DROP and the second UPDATE the values are only in thesisPrev:
  // onUpgrade's transaction is what keeps them if it stops there.
  Future<void> _optionalThesis(Migrator m, Schema5 schema) async {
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
  }

  Future<void> _createDevice() => customStatement(
    'INSERT INTO "SyncDevice" ("id", "deviceId") VALUES (1, ?)',
    [uuidV4()],
  );
}

/// Whether opening got as far as starting drift's isolate: drift asks for the
/// directory (its default one here) after loading SQLite, right before that.
class _ConnectionStart {
  var reached = false;

  Future<Object> directory() async {
    final directory = await getApplicationDocumentsDirectory();
    reached = true;
    return directory;
  }
}
