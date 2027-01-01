import 'dart:io';

import 'package:drift/drift.dart'
    show OpeningDetails, QueryExecutor, QueryExecutorUser;
import 'package:drift/native.dart';

import 'generated/schema.dart';

/// Runs [body] on [file] as it is: no migrations, and its version untouched.
Future<T> onRawFile<T>(
  File file,
  Future<T> Function(QueryExecutor raw) body,
) async {
  final raw = NativeDatabase(file, enableMigrations: false);
  try {
    await raw.ensureOpen(const _NoMigrations());
    return await body(raw);
  } finally {
    await raw.close();
  }
}

class _NoMigrations implements QueryExecutorUser {
  const _NoMigrations();

  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

/// Writes [file] as the app at [version] left it, with invented rows.
Future<void> writeOldDatabase(File file, int version) async {
  const at = '2026-01-05T09:00:00.000Z';
  final db = GeneratedHelper().databaseForVersion(
    NativeDatabase(file),
    version,
  );
  for (final sql in [
    '''INSERT INTO "Settings" ("id", "residence") VALUES (1, 'gipuzkoa')''',
    for (final (id, thesis) in [
      ('XX00TEST0001', 'CORE'),
      ('XX00TEST0002', 'CONVICTION'),
      ('XX00TEST0003', 'TACTICAL'),
    ])
      '''INSERT INTO "Instrument" ("id", "name", "type", "ter", "thesis", "createdAt")
         VALUES ('$id', 'Test $id', 'ETF', '0.0022', '$thesis', '$at')''',
    '''INSERT INTO "LedgerEntry" ("id", "ts", "type", "instrumentId", "quantity", "price",
         "grossAmount", "currency", "account", "source", "externalId", "createdAt")
       VALUES ('row-1', '$at', 'BUY', 'XX00TEST0001', '1.50', '100.10',
         '150.150', 'EUR', 'trade-republic', 'TR_CSV', 't-1', '$at')''',
    '''INSERT INTO "FxRate" ("id", "base", "quote", "day", "rate", "source", "createdAt")
       VALUES ('fx-1', 'EUR', 'USD', '2026-01-05', '1.0350', 'ECB', '$at')''',
    if (version < 3)
      '''INSERT INTO "PriceSnapshot" ("id", "instrumentId", "price", "currency", "asOf", "createdAt")
         VALUES ('price-1', 'XX00TEST0001', '101.20', 'EUR', '$at', '$at')''',
    if (version >= 2) ...[
      '''INSERT INTO "SyncDevice" ("id", "deviceId", "lastHlc")
         VALUES (1, '00000000-0000-4000-8000-000000000001', '001767603600000-0001-device-a')''',
      '''INSERT INTO "SyncPeer" ("deviceId", "name", "seen")
         VALUES ('00000000-0000-4000-8000-000000000002', 'PC', '001767603600000-0000-device-b')''',
      '''UPDATE "Instrument" SET "thesisHlc" = '001767603600000-0000-device-a' ''',
    ],
  ]) {
    await db.customStatement(sql);
  }
  await db.close();
}
