import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quoin/src/app/startup/startup.dart';
import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/features/portfolio/data/database/prices_database.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:quoin/src/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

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
  Future<void> Function()? initializeGlass,
  int Function()? reportedErrors,
  bool forcePlain = false,
  Duration glassTimeout = const Duration(seconds: 2),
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
  initializeGlass: initializeGlass ?? () async {},
  reportedErrors: reportedErrors ?? () => 0,
  forcePlain: forcePlain,
  glassTimeout: glassTimeout,
  closeTimeout: const Duration(milliseconds: 100),
);

void main() {
  test('every step passing hands over what the app needs', () async {
    final result = await Startup(fakeSteps()).run();
    expect(result, isA<StartupReady>());
    final ready = result as StartupReady;
    expect(ready.environment.glassReady, isTrue);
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

  group('glass', () {
    Future<(StartupReady, int)> start({
      bool android = true,
      int? sdk,
      Future<void> Function()? initialize,
      int Function()? reportedErrors,
      bool forcePlain = false,
    }) async {
      var calls = 0;
      final result = await Startup(
        fakeSteps(
          android: android,
          androidSdk: () async => sdk,
          initializeGlass: () {
            calls += 1;
            return initialize?.call() ?? Future.value();
          },
          reportedErrors: reportedErrors,
          forcePlain: forcePlain,
          glassTimeout: const Duration(milliseconds: 50),
        ),
      ).run();
      return (result as StartupReady, calls);
    }

    test('is never initialised up to Android 12L', () async {
      for (final sdk in [null, 31, 32]) {
        final (ready, calls) = await start(sdk: sdk);
        expect(calls, 0, reason: 'API $sdk');
        expect(ready.environment.glassReady, isFalse);
      }
    });

    test('is initialised from Android 13', () async {
      final (ready, calls) = await start(sdk: 33);
      expect(calls, 1);
      expect(ready.environment.glassReady, isTrue);
    });

    test('is not initialised when forced plain', () async {
      final (ready, calls) = await start(sdk: 36, forcePlain: true);
      expect(calls, 0);
      expect(ready.environment.glassReady, isFalse);
    });

    test('throwing falls back to plain and start-up goes on', () async {
      final (ready, _) = await start(
        sdk: 36,
        initialize: () async => throw StateError('shader'),
      );
      expect(ready.environment.glassReady, isFalse);
    });

    test('hanging falls back to plain after its time limit', () async {
      final (ready, _) = await start(
        sdk: 36,
        initialize: () => Completer<void>().future,
      );
      expect(ready.environment.glassReady, isFalse);
    });

    test(
      'reporting an error instead of throwing falls back to plain',
      () async {
        var errors = 0;
        final (ready, _) = await start(
          sdk: 36,
          initialize: () async => errors += 1,
          reportedErrors: () => errors,
        );
        expect(ready.environment.glassReady, isFalse);
      },
    );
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

    test('says no when closing does not finish in time', () async {
      final db = FakeDatabase(onClose: () => Completer<void>().future);
      final startup = Startup(
        fakeSteps(
          openDatabase: () => db,
          claimDevice: (_, _) async => throw StateError('x'),
        ),
      );
      await startup.run();
      expect(await startup.release(), isFalse);
    });
  });
}
