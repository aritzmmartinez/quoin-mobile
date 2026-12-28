import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quoin_core/quoin_core.dart' show ecbSource, sampleMarker;

import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/features/portfolio/data/database/prices_database.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:quoin/src/features/portfolio/data/seed/sample_portfolio.dart';
import 'package:quoin/src/features/portfolio/domain/entities/sample_instrument.dart';

final quoinDatabaseProvider = Provider<QuoinDatabase>(
  (ref) => throw UnimplementedError('quoinDatabaseProvider not overridden'),
);

final pricesDatabaseProvider = Provider<PricesDatabase>(
  (ref) => throw UnimplementedError('pricesDatabaseProvider not overridden'),
);

final portfolioLocalDataSourceProvider = Provider<PortfolioLocalDataSource>(
  (ref) => PortfolioLocalDataSource(
    ref.watch(quoinDatabaseProvider),
    ref.watch(pricesDatabaseProvider),
  ),
);

class PortfolioRows {
  const PortfolioRows({
    required this.settings,
    required this.instruments,
    required this.entries,
    required this.prices,
    required this.rates,
  });

  final SettingsRow settings;
  final List<InstrumentRow> instruments;
  final List<LedgerEntryRow> entries;
  final List<PriceSnapshotRow> prices;
  final List<FxRateRow> rates;
}

class PortfolioLocalDataSource {
  PortfolioLocalDataSource(this._db, this._prices, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final QuoinDatabase _db;
  final PricesDatabase _prices;
  final DateTime Function() _now;

  Future<PortfolioRows> read() => _guard(() async {
    final prices = await _prices.latestPrices().get();
    return _db.transaction(
      () async => PortfolioRows(
        settings: await _db.select(_db.settings).getSingle(),
        instruments: await _db.select(_db.instrument).get(),
        entries: await (_db.select(
          _db.ledgerEntry,
        )..orderBy([(e) => OrderingTerm.asc(e.ts)])).get(),
        prices: prices,
        rates: await (_db.select(
          _db.fxRate,
        )..where((r) => r.source.equals(ecbSource))).get(),
      ),
    );
  });

  Future<List<PriceSnapshotRow>> priceSeries(String instrumentId) =>
      _guard(() => _prices.seriesOf(instrumentId).get());

  Future<List<PriceSnapshotRow>> priceHistories(List<String> instrumentIds) =>
      _guard(() => _prices.seriesOfAll(instrumentIds).get());

  /// Refuses a ledger that holds anything: a sync may have filled it after
  /// the empty screen was drawn.
  Future<void> loadSample(DateTime now, SampleNames names) => _guard(() async {
    final sample = SamplePortfolio(now, names);
    await _db.transaction(() async {
      final held = await (_db.select(_db.ledgerEntry)..limit(1)).get();
      if (held.isNotEmpty) {
        throw const StorageException('The ledger is not empty');
      }
      await _db.batch((batch) {
        batch
          ..insertAll(_db.instrument, sample.instruments)
          ..insertAll(_db.ledgerEntry, sample.entries);
      });
    });
    await _prices.batch(
      (batch) => batch.insertAll(
        _prices.priceSnapshot,
        sample.prices,
        mode: InsertMode.insertOrReplace,
      ),
    );
  });

  Future<bool> renameSample(SampleNames names) => _guard(
    () => _db.transaction(() async {
      var renamed = 0;
      for (final instrument in SampleInstrument.values) {
        final name = names(instrument);
        renamed +=
            await (_db.update(_db.instrument)..where(
                  (i) => i.id.equals(instrument.id) & i.name.equals(name).not(),
                ))
                .write(InstrumentCompanion(name: Value(name)));
      }
      return renamed > 0;
    }),
  );

  Future<void> clearSample() => _guard(() async {
    await _db.transaction(() async {
      final planned = await (_db.select(
        _db.portfolioTargetLine,
      )..where((l) => l.instrumentId.contains(sampleMarker))).get();
      await (_db.delete(_db.ledgerEntry)..where(
            (e) =>
                e.externalId.contains(sampleMarker) |
                e.instrumentId.contains(sampleMarker),
          ))
          .go();
      await (_db.delete(
        _db.etfHolding,
      )..where((h) => h.instrumentId.contains(sampleMarker))).go();
      await (_db.delete(
        _db.etfHoldingBlock,
      )..where((b) => b.instrumentId.contains(sampleMarker))).go();
      await (_db.delete(
        _db.portfolioTargetLine,
      )..where((l) => l.instrumentId.contains(sampleMarker))).go();
      for (final id in {for (final line in planned) line.targetId}) {
        final left = await (_db.select(
          _db.portfolioTargetLine,
        )..where((l) => l.targetId.equals(id))).get();
        if (left.isNotEmpty) continue;
        await (_db.delete(
          _db.portfolioTarget,
        )..where((t) => t.id.equals(id))).go();
      }
      await (_db.delete(_db.securityIdentity)..where(
            (i) =>
                i.identity.contains(sampleMarker) |
                i.canonicalId.contains(sampleMarker),
          ))
          .go();
      await (_db.delete(
        _db.syncTombstone,
      )..where((t) => t.key.contains(sampleMarker))).go();
      await (_db.delete(
        _db.instrument,
      )..where((i) => i.id.contains(sampleMarker))).go();
      final real = await (_db.select(_db.ledgerEntry)..limit(1)).get();
      if (real.isEmpty) await _db.delete(_db.fxRate).go();
    });
    await _prices.transaction(() async {
      await (_prices.delete(
        _prices.priceSnapshot,
      )..where((p) => p.instrumentId.contains(sampleMarker))).go();
      await (_prices.delete(
        _prices.priceSeries,
      )..where((p) => p.instrumentId.contains(sampleMarker))).go();
      await (_prices.delete(
        _prices.krakenSeries,
      )..where((p) => p.instrumentId.contains(sampleMarker))).go();
    });
  });

  Future<void> setExposure(String id, String? kind, String? leafId) => _guard(
    () => _db.transaction(() async {
      final row = await (_db.select(
        _db.instrument,
      )..where((i) => i.id.equals(id))).getSingleOrNull();
      if (row == null) throw StorageException('No instrument $id');
      if (row.exposureKind == kind && row.exposureLeafId == leafId) return;
      final hlc = await _db.stamp(_now().millisecondsSinceEpoch);
      await (_db.update(_db.instrument)..where((i) => i.id.equals(id))).write(
        InstrumentCompanion(
          exposureKind: Value(kind),
          exposureLeafId: Value(leafId),
          exposureHlc: Value(hlc),
        ),
      );
    }),
  );

  Future<void> clear() => _guard(() async {
    await _db.transaction(_deleteAll);
    await _prices.transaction(_deletePrices);
  });

  Future<void> _deleteAll() async {
    await _db.delete(_db.ledgerEntry).go();
    await _db.delete(_db.fxRate).go();
    await _db.delete(_db.instrument).go();
  }

  Future<void> _deletePrices() async {
    await _prices.delete(_prices.priceSnapshot).go();
    await _prices.delete(_prices.priceSeries).go();
    await _prices.delete(_prices.krakenSeries).go();
  }

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on StorageException {
      rethrow;
    } on Exception catch (e) {
      throw StorageException(e);
    }
  }
}
