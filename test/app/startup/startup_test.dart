import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quoin/src/app/startup/startup.dart';
import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/features/portfolio/data/database/prices_database.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:quoin/src/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:quoin/src/features/sync/data/datasources/device_identity_datasource.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../drift/quoin/old_database.dart';
import '../../helpers.dart';

/// A database whose closing a test decides.
class FakeDatabase extends QuoinDatabase {
  FakeDatabase({this.onClose}) : super(NativeDatabase.memory()) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  }

  final Future<void> Function()? onClose;
  var closes = 0;

  @override
  Future<void> close() async {
    closes += 1;
    if (onClose case final close?) return close();
    return super.close();
  }
}

Future<SharedPreferencesWithCache> memoryPreferences([
  Map<String, Object> values = const {},
]) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(values);
  return SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: preferenceKeys,
    ),
  );
}

/// Steps that all succeed unless a test replaces one.
StartupSteps fakeSteps({
  bool android = false,
  Future<int?> Function()? androidSdk,
  Future<SharedPreferencesWithCache> Function()? preferences,
  Future<Directory> Function()? supportDirectory,
  QuoinDatabase Function()? openDatabase,
  PricesDatabase Function()? openPrices,
  Future<void> Function(QuoinDatabase, Directory)? claimDevice,
}) => StartupSteps(
  android: android,
  androidSdk: androidSdk ?? () async => null,
  preferences: preferences ?? memoryPreferences,
  supportDirectory:
      supportDirectory ??
      () async => Directory.systemTemp.createTempSync('quoin-start-'),
  openDatabase: openDatabase ?? memoryDatabase,
  claimDevice: claimDevice ?? (_, _) async {},
  openPrices: openPrices ?? memoryPrices,
  closeTimeout: const Duration(milliseconds: 100),
);

Future<void> droppingLooseErrors(Future<void> Function() body) {
  final done = Completer<void>();
  runZonedGuarded(() async {
    try {
      await body();
      done.complete();
    } on Object catch (error, stack) {
      done.completeError(error, stack);
    }
  }, (_, _) {});
  return done.future;
}

class _RealDatabase {
  _RealDatabase({this.claim}) {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    final messenger = binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(_channel, (_) async => fails ? 0 : _dir.path);
    addTearDown(() {
      messenger.setMockMethodCallHandler(_channel, null);
      _dir.deleteSync(recursive: true);
    });
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  }

  static const _channel = MethodChannel('plugins.flutter.io/path_provider');
  final _dir = Directory.systemTemp.createTempSync('quoin-open-');

  final Future<void> Function()? claim;

  /// Whether opening stops before drift starts its isolate.
  var fails = true;
  var opened = 0;

  File get file => File('${_dir.path}/quoin.sqlite');

  late final startup = Startup(
    fakeSteps(
      supportDirectory: () async => _dir,
      openDatabase: () {
        opened += 1;
        return QuoinDatabase.open();
      },
      claimDevice: (db, dir) =>
          claim?.call() ?? DeviceIdentityDataSource(db, dir).claim(),
    ),
  );
}

void main() {
  test('every step passing hands over what the app needs', () async {
    final result = await Startup(fakeSteps()).run();
    expect(result, isA<StartupReady>());
    final ready = result as StartupReady;
    await ready.database.close();
    await ready.prices.close();
  });

  group('a failing step ends in a failure naming it, never a throw', () {
    Future<StartupFailed> failed(StartupSteps steps) async {
      final result = await Startup(steps).run();
      expect(result, isA<StartupFailed>());
      return result as StartupFailed;
    }

    test('preferences throwing an exception', () async {
      final f = await failed(
        fakeSteps(preferences: () async => throw const StorageException('x')),
      );
      expect(f.stage, StartupStage.preferences);
      expect(f.preferences, isNull);
    });

    test('preferences throwing an error', () async {
      final f = await failed(
        fakeSteps(preferences: () async => throw StateError('x')),
      );
      expect(f.stage, StartupStage.preferences);
      expect(f.error, isA<StateError>());
    });

    test('the support directory missing', () async {
      final f = await failed(
        fakeSteps(
          supportDirectory: () async =>
              throw MissingPlatformDirectoryException('x'),
        ),
      );
      expect(f.stage, StartupStage.storage);
      expect(f.preferences, isNotNull, reason: 'read before it failed');
    });

    test('the database not opening', () async {
      final f = await failed(
        fakeSteps(
          openDatabase: () =>
              throw ArgumentError('Failed to load dynamic library'),
        ),
      );
      expect(f.stage, StartupStage.database);
    });

    test('claiming the device throwing an error', () async {
      final f = await failed(
        fakeSteps(claimDevice: (_, _) async => throw StateError('no row')),
      );
      expect(f.stage, StartupStage.database);
    });

    test('the Android level failing is not a failure', () async {
      final result = await Startup(
        fakeSteps(android: true, androidSdk: () async => throw StateError('x')),
      ).run();
      expect(result, isA<StartupReady>());
      expect(result.androidSdk, isNull);
    });
  });

  test(
    'claiming the device throwing an exception still opens the app',
    () async {
      final result = await Startup(
        fakeSteps(
          claimDevice: (_, _) async => throw const StorageException('busy'),
        ),
      ).run();
      expect(result, isA<StartupReady>());
    },
  );

  group('a database that does not open stops start-up and keeps its file:', () {
    Future<void> stops(_RealDatabase real) async {
      real.fails = false;
      var claims = 0;
      final startup = Startup(
        fakeSteps(
          openDatabase: QuoinDatabase.open,
          claimDevice: (_, _) async => claims += 1,
        ),
      );
      for (var attempt = 1; attempt <= 2; attempt++) {
        final result = await startup.run();
        expect(result, isA<StartupFailed>());
        expect((result as StartupFailed).stage, StartupStage.database);
        expect(claims, 0);
        expect(await startup.release(), isTrue, reason: 'nothing left open');
      }
    }

    test('a folder in its place', () async {
      final real = _RealDatabase();
      final inside = File('${real.file.path}/kept.txt')
        ..createSync(recursive: true)
        ..writeAsStringSync('kept');
      await droppingLooseErrors(() => stops(real));
      expect(inside.readAsStringSync(), 'kept');
    });

    test('a damaged file', () async {
      final real = _RealDatabase();
      final bytes = List.generate(8192, (i) => i * 7 % 251);
      real.file.writeAsBytesSync(bytes);
      await droppingLooseErrors(() => stops(real));
      expect(real.file.readAsBytesSync(), bytes);
    });

    test('a file with a good header and a damaged schema', () async {
      final real = _RealDatabase();
      final db = QuoinDatabase(NativeDatabase(real.file));
      await db.select(db.settings).get();
      await db.close();
      final bytes = real.file.readAsBytesSync()..fillRange(100, 4096, 0xff);
      real.file.writeAsBytesSync(bytes);
      await droppingLooseErrors(() => stops(real));
      expect(real.file.readAsBytesSync(), bytes);
    });

    Future<void> migrationFails(String obstacle) async {
      final real = _RealDatabase();
      await writeOldDatabase(real.file, 1);
      await onRawFile(real.file, (raw) => raw.runCustom(obstacle));
      final bytes = real.file.readAsBytesSync();
      await droppingLooseErrors(() => stops(real));
      expect(real.file.readAsBytesSync(), bytes);
    }

    test(
      'a migration that fails halfway',
      () => migrationFails('CREATE VIEW "SyncDevice" AS SELECT 1'),
    );

    test(
      'a migration an older version of the app left halfway',
      () => migrationFails(
        'ALTER TABLE "Instrument" ADD COLUMN "quoteSymbolHlc" TEXT',
      ),
    );
  });

  test('claiming the device failing leaves the app with a database that '
      'works', () async {
    final real = _RealDatabase(
      claim: () async => throw const StorageException('busy'),
    )..fails = false;
    final ready = await real.startup.run() as StartupReady;
    expect(
      await ready.database.select(ready.database.settings).get(),
      hasLength(1),
    );
    await ready.database.close();
    await ready.prices.close();
  });

  test('the bar gets the Android level start-up read', () async {
    final ready =
        await Startup(fakeSteps(android: true, androidSdk: () async => 36))
                .run()
            as StartupReady;
    expect(ready.environment.android, isTrue);
    expect(ready.environment.androidSdk, 36);
  });

  group('release', () {
    test('closes the connection a failed run left open', () async {
      final db = FakeDatabase();
      final startup = Startup(
        fakeSteps(
          openDatabase: () => db,
          claimDevice: (_, _) async => throw StateError('x'),
        ),
      );
      await startup.run();
      expect(await startup.release(), isTrue);
      expect(db.closes, 1);
    });

    test('with no connection open there is nothing to close', () async {
      final startup = Startup(
        fakeSteps(preferences: () async => throw StateError('x')),
      );
      await startup.run();
      expect(await startup.release(), isTrue);
    });

    test('a database that never opened is not a failed close: the next run '
        'opens it', () async {
      final real = _RealDatabase();
      await droppingLooseErrors(() async {
        expect(await real.startup.run(), isA<StartupFailed>());
        expect(real.file.existsSync(), isFalse);
        expect(await real.startup.release(), isTrue);

        real.fails = false;
        final ready = await real.startup.run() as StartupReady;
        expect(real.opened, 2);
        expect(real.file.existsSync(), isTrue);
        expect(
          await ready.database.select(ready.database.syncDevice).get(),
          hasLength(1),
        );
        await ready.database.close();
        await ready.prices.close();
      });
    });

    test('a database that fails to open twice can be tried again', () async {
      final real = _RealDatabase();
      await droppingLooseErrors(() async {
        for (var attempt = 1; attempt <= 2; attempt++) {
          final result = await real.startup.run();
          expect((result as StartupFailed).stage, StartupStage.database);
          expect(result.error, isA<TypeError>());
          expect(real.opened, attempt, reason: 'one try per run');
          expect(await real.startup.release(), isTrue);
        }
      });
    });

    test('says no when closing throws', () async {
      final db = FakeDatabase(onClose: () async => throw StateError('busy'));
      final startup = Startup(
        fakeSteps(
          openDatabase: () => db,
          claimDevice: (_, _) async => throw StateError('x'),
        ),
      );
      await startup.run();
      expect(await startup.release(), isFalse);
    });

    test('says no when an open database does not close in time', () async {
      final db = FakeDatabase(onClose: () => Completer<void>().future);
      final startup = Startup(
        fakeSteps(
          openDatabase: () => db,
          claimDevice: (db, _) async {
            expect(await db.select(db.syncDevice).get(), hasLength(1));
            throw StateError('x');
          },
        ),
      );
      final failed = await startup.run() as StartupFailed;
      expect(failed.error, isA<StateError>(), reason: 'it did open');
      expect(await startup.release(), isFalse);
    });
  });
}
