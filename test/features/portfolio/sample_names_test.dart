import 'package:drift/drift.dart' show TableInfo;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/features/portfolio/data/database/prices_database.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:quoin/src/features/portfolio/data/datasources/portfolio_local_datasource.dart';
import 'package:quoin/src/features/portfolio/domain/entities/sample_instrument.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/sample_names.dart';
import 'package:quoin_core/quoin_core.dart' show sampleMarker;

import '../../helpers.dart';

final _english = sampleNames(lookupAppLocalizations(const Locale('en')));

const _real = 'XX00TEST0001';

/// Every row of every table, as stored.
Future<Map<String, List<Map<String, Object?>>>> _dump(QuoinDatabase db) async =>
    {
      for (final TableInfo(:actualTableName) in db.allTables)
        actualTableName: [
          for (final row
              in await db
                  .customSelect('SELECT * FROM "$actualTableName" ORDER BY 1')
                  .get())
            {...row.data},
        ],
    };

Future<List<String>> _names(QuoinDatabase db) async => [
  for (final SampleInstrument(:id) in SampleInstrument.values)
    (await (db.select(
      db.instrument,
    )..where((i) => i.id.equals(id))).getSingle()).name,
];

List<String> _all(SampleNames names) => [
  for (final instrument in SampleInstrument.values) names(instrument),
];

void main() {
  test('every sample instrument is marked, with a name of its own in each '
      'language', () {
    for (final names in [spanishSampleNames, _english]) {
      expect(_all(names).toSet(), hasLength(SampleInstrument.values.length));
    }
    for (final instrument in SampleInstrument.values) {
      expect(instrument.id, contains(sampleMarker));
      expect(_english(instrument), isNot(spanishSampleNames(instrument)));
    }
  });

  group('renaming the sample', () {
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

    test('changes the names and nothing else: no field, no mark, no row to '
        'sync', () async {
      await store.loadSample(testNow, spanishSampleNames);
      await store.setExposure(SampleInstrument.fund.id, 'COMMODITY', null);
      await db.customStatement(
        'UPDATE "Instrument" SET "thesis" = \'CORE\', "thesisHlc" = ?, '
        '"ter" = \'0.002\' WHERE "id" = ?',
        ['001761599940000-0000-dev-x', SampleInstrument.fund.id],
      );
      // A real instrument may carry the very name the sample had.
      await db.customStatement(
        'INSERT INTO "Instrument" ("id", "name", "type", "createdAt") '
        "VALUES ('$_real', ?, 'ETF', '2026-10-30T10:00:00.000Z')",
        [spanishSampleNames(SampleInstrument.fund)],
      );
      final before = await _dump(db);

      expect(await store.renameSample(_english), isTrue);

      expect(await _names(db), _all(_english));
      final after = await _dump(db);
      for (final row in after['Instrument']!) {
        final id = row['id'];
        if (id == _real) continue;
        row['name'] = before['Instrument']!.firstWhere(
          (r) => r['id'] == id,
        )['name'];
      }
      expect(after, before, reason: 'marks, clock and tombstones included');
    });

    test('is idempotent, and goes back', () async {
      await store.loadSample(testNow, spanishSampleNames);
      expect(await store.renameSample(spanishSampleNames), isFalse);
      expect(await store.renameSample(_english), isTrue);
      expect(await store.renameSample(_english), isFalse);
      expect(await store.renameSample(spanishSampleNames), isTrue);
      expect(await _names(db), _all(spanishSampleNames));
    });

    test('with no sample writes nothing', () async {
      final before = await _dump(db);
      expect(await store.renameSample(_english), isFalse);
      expect(await _dump(db), before);
    });
  });

  group('the app', () {
    final spanish = spanishSampleNames(SampleInstrument.fund);
    final english = _english(SampleInstrument.fund);

    testWidgets('renames at start-up a sample loaded in Spanish, and follows '
        'the language picked in Settings', (tester) async {
      final stores = await sampleStores();
      await pumpApp(
        tester,
        database: stores.database,
        prices: stores.prices,
        prefs: {'locale': 'en'},
      );
      expect(await _names(stores.database), _all(_english));
      await tester.tap(find.text('Portfolio'));
      await tester.pumpAndSettle();
      expect(find.text(english), findsOneWidget);
      expect(find.text(spanish), findsNothing);

      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Español').last);
      await tester.pumpAndSettle();
      expect(await _names(stores.database), _all(spanishSampleNames));
      await tester.tap(find.text('Cartera').last);
      await tester.pumpAndSettle();
      expect(find.text(spanish), findsOneWidget);
      expect(find.text(english), findsNothing);
    });

    testWidgets('follows the system language', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('es')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final stores = await sampleStores();
      await pumpApp(tester, database: stores.database, prices: stores.prices);
      expect(await _names(stores.database), _all(spanishSampleNames));

      tester.platformDispatcher.localesTestValue = const [Locale('en')];
      await tester.pumpAndSettle();
      expect(await _names(stores.database), _all(_english));
    });

    testWidgets('loads the sample in its language', (tester) async {
      final db = memoryDatabase();
      await pumpApp(tester, database: db, prefs: {'locale': 'en'});
      final offer = find.text('Try a sample portfolio');
      await tester.ensureVisible(offer);
      await tester.tap(offer);
      await tester.pumpAndSettle();
      expect(await _names(db), _all(_english));
    });
  });
}
