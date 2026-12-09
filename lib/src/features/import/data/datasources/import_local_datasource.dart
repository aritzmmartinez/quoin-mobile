import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/features/import/data/models/ledger_companions.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart'
    show LedgerEntryCompanion, QuoinDatabase;
import 'package:quoin/src/features/portfolio/data/datasources/portfolio_local_datasource.dart';

final importLocalDataSourceProvider = Provider(
  (ref) => ImportLocalDataSource(ref.watch(quoinDatabaseProvider)),
);

/// Writes imports to the ledger. Rows are deduplicated by their source's id,
/// the unique (source, externalId) key.
class ImportLocalDataSource {
  const ImportLocalDataSource(this._db);

  final QuoinDatabase _db;

  /// The stored residence, by its name.
  Future<String> residence() => _guard(
    () async => (await _db.select(_db.settings).getSingle()).residence,
  );

  Future<Map<String, String>> names() => _guard(() async {
    final rows = await _db.select(_db.instrument).get();
    return {for (final row in rows) row.id: row.name};
  });

  Future<Set<String>> rewardRefids() => _guard(() async {
    final e = _db.ledgerEntry;
    final rows =
        await (_db.selectOnly(e)
              ..addColumns([e.externalId])
              ..where(
                e.source.equals('KRAKEN_CSV') &
                    e.type.equals(TradeType.buy.code) &
                    e.note.equals(krakenRewardNote) &
                    e.externalId.isNotNull(),
              ))
            .get();
    return {for (final row in rows) row.read(e.externalId)!};
  });

  /// The rows of [events] already stored, with the fields the rewrite
  /// registry reads.
  Future<StoredRows> stored(List<LedgerEvent> events) =>
      _guard(() => _stored(events));

  /// Writes [batch] in one transaction and returns the rows stored before it:
  /// instruments upserted without their manual fields, events not yet stored
  /// inserted, and stored rows moved along the rewrite registry (never back).
  Future<StoredRows> write(MappedBatch batch, DateTime now) => _guard(
    () => _db.transaction(() async {
      final at = now.toUtc();
      for (final instrument in batch.instruments) {
        await _db
            .into(_db.instrument)
            .insert(
              instrument.toInsert(at),
              onConflict: DoUpdate((_) => instrument.toUpdate()),
            );
      }

      final stored = await _stored(batch.events);
      final fresh = [
        for (final event in batch.events)
          if (_storedOf(event, stored) == null) event.toInsert(at),
      ];
      await _db.batch((b) => b.insertAll(_db.ledgerEntry, fresh));

      for (final event in batch.events) {
        final fields = _storedOf(event, stored);
        if (fields == null) continue;
        final patch = importPatch(event, fields);
        if (patch.isEmpty) continue;
        await (_db.update(_db.ledgerEntry)..where(
              (e) =>
                  e.source.equals(event.source) &
                  e.externalId.equals(event.externalId!),
            ))
            .write(
              LedgerEntryCompanion(
                funding: Value.absentIfNull(patch['funding']),
                taxWithheld: Value.absentIfNull(patch['taxWithheld']),
              ),
            );
      }
      return stored;
    }),
  );

  Future<StoredRows> _stored(List<LedgerEvent> events) async {
    final sources = {
      for (final event in events)
        if ((event.externalId ?? '').isNotEmpty) event.source,
    };
    if (sources.isEmpty) return {};
    final e = _db.ledgerEntry;
    final rows =
        await (_db.selectOnly(e)
              ..addColumns([e.source, e.externalId, e.funding, e.taxWithheld])
              ..where(e.externalId.isNotNull() & e.source.isIn(sources)))
            .get();
    return {
      for (final row in rows)
        (row.read(e.source)!, row.read(e.externalId)!): {
          'funding': row.read(e.funding)!,
          'taxWithheld': row.read(e.taxWithheld)!,
        },
    };
  }

  Map<String, String>? _storedOf(LedgerEvent event, StoredRows stored) {
    final id = event.externalId;
    return id == null || id.isEmpty ? null : stored[(event.source, id)];
  }

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on Exception catch (e) {
      throw StorageException(e);
    }
  }
}
