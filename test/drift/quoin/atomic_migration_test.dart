import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';

import 'old_database.dart';

/// Throws instead of running the statement number [at] of an opening, except
/// the `pragma user_version` drift runs after each step: it ignores its error.
class _FailAt extends QueryInterceptor {
  _FailAt(this.at);

  final int at;
  var _ran = 0;

  bool get failed => _ran > at;

  /// Whether it failed once the migration was over, in `beforeOpen`.
  var migrated = false;

  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      executor.ensureOpen(_Intercepted(user, this));

  @override
  Future<void> runCustom(QueryExecutor executor, String sql, List<Object?> a) {
    if (!sql.startsWith('pragma user_version') && _ran++ == at) {
      migrated = sql.startsWith('PRAGMA foreign_keys');
      throw StateError('stopped before: $sql');
    }
    return executor.runCustom(sql, a);
  }
}

/// drift hands migrations the executor under the interceptor.
class _Intercepted implements QueryExecutorUser {
  _Intercepted(this.user, this.interceptor);

  final QueryExecutorUser user;
  final QueryInterceptor interceptor;

  @override
  int get schemaVersion => user.schemaVersion;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) =>
      user.beforeOpen(executor.interceptWith(interceptor), details);
}

/// The version, the schema and every row, as text.
Future<String> _contents(File file) => onRawFile(file, (raw) async {
  final schema = await raw.runSelect(
    'SELECT type, name, sql FROM sqlite_master ORDER BY type, name',
    const [],
  );
  return [
    await _version(raw),
    for (final entry in schema) entry.values,
    for (final entry in schema)
      if (entry['type'] == 'table')
        for (final row in await raw.runSelect(
          'SELECT * FROM "${entry['name']}"',
          const [],
        ))
          [entry['name'], ...row.values],
  ].join('\n');
});

Future<Object?> _version(QueryExecutor raw) async =>
    (await raw.runSelect('PRAGMA user_version', const [])).single.values.single;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('quoin-atomic-');
    file = File('${dir.path}/quoin.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> seed(int version) async {
    if (file.existsSync()) file.deleteSync();
    if (version == 0) {
      await onRawFile(file, (raw) => raw.runCustom('VACUUM'));
    } else {
      await writeOldDatabase(file, version);
    }
  }

  for (final version in [0, 1, 2, 3, 4]) {
    final name = version == 0 ? 'creating' : 'upgrading from v$version';

    test('$name and failing at any statement leaves the file as it was, or '
        'migrated, and the next opening finishes', () async {
      var stops = 0;
      for (; ; stops++) {
        await seed(version);
        final before = await _contents(file);
        final failAt = _FailAt(stops);
        final db = QuoinDatabase(NativeDatabase(file).interceptWith(failAt));
        Object? error;
        try {
          await db.customSelect('SELECT 1').get();
        } on StateError catch (e) {
          error = e;
        }
        await db.close();
        if (!failAt.failed) break;
        expect(error, isNotNull, reason: 'statement $stops');
        if (failAt.migrated) {
          expect(await _contents(file), startsWith('5\n'));
        } else {
          expect(await _contents(file), before, reason: '$error');
        }

        final again = QuoinDatabase(NativeDatabase(file));
        await again.validateDatabaseSchema();
        await again.close();
      }
      expect(stops, greaterThan(7));
    });

    test('$name leaves foreign keys on', () async {
      await seed(version);
      final db = QuoinDatabase(NativeDatabase(file));
      final on = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(on.data.values.single, 1);
      await expectLater(
        db.customStatement(
          'INSERT INTO "PortfolioTargetLine" '
          '("id", "targetId", "instrumentId", "monthlyAmount") '
          "VALUES ('line-1', 'no-target', 'no-instrument', '1')",
        ),
        throwsA(isA<SqliteException>()),
      );
      await db.close();
    });
  }

  for (final version in [1, 2, 3, 4]) {
    test('upgrading a file from v$version keeps its rows and ends with the '
        'schema of a new database', () async {
      await seed(version);
      Future<Map<String, List<Map<String, Object?>>>> rows(
        Map<String, List<String>> columns,
      ) => onRawFile(
        file,
        (raw) async => {
          for (final MapEntry(key: table, value: names) in columns.entries)
            table: await raw.runSelect(
              'SELECT ${names.map((n) => '"$n"').join(', ')} FROM "$table" '
              'ORDER BY 1',
              const [],
            ),
        },
      );

      final columns = await onRawFile(
        file,
        (raw) async => {
          for (final table in await raw.runSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
            const [],
          ))
            // v3 moves the prices to a database of their own.
            if (table['name'] != 'PriceSnapshot')
              table['name']! as String: [
                for (final column in await raw.runSelect(
                  'PRAGMA table_info("${table['name']}")',
                  const [],
                ))
                  column['name']! as String,
              ],
        },
      );
      final before = await rows(columns);
      for (final table in ['Instrument', 'LedgerEntry', 'FxRate', 'Settings']) {
        expect(before[table], isNotEmpty, reason: table);
      }

      final db = QuoinDatabase(NativeDatabase(file));
      await db.validateDatabaseSchema();
      expect(await db.select(db.syncDevice).get(), hasLength(1));
      await db.close();

      expect(await rows(columns), before);
      expect(await onRawFile(file, _version), 5);
    });
  }
}
