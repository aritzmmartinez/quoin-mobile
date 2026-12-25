import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quoin/src/app/startup/bar_style.dart';
import 'package:quoin/src/features/portfolio/data/database/prices_database.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:quoin/src/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:quoin/src/features/sync/data/datasources/device_identity_datasource.dart';
import 'package:quoin/src/ui/organisms/quoin_bar_surface.dart';

enum StartupStage { preferences, storage, database }

class StartupSteps {
  const StartupSteps({
    required this.android,
    required this.androidSdk,
    required this.preferences,
    required this.supportDirectory,
    required this.openDatabase,
    required this.claimDevice,
    required this.openPrices,
    required this.initializeGlass,
    required this.reportedErrors,
    this.forcePlain = false,
    this.glassTimeout = const Duration(seconds: 2),
    this.closeTimeout = const Duration(seconds: 5),
  });

  factory StartupSteps.device({required int Function() reportedErrors}) =>
      StartupSteps(
        android: Platform.isAndroid,
        androidSdk: _androidSdk,
        preferences: () => SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(
            allowList: preferenceKeys,
          ),
        ),
        supportDirectory: getApplicationSupportDirectory,
        openDatabase: QuoinDatabase.open,
        claimDevice: (db, support) =>
            DeviceIdentityDataSource(db, support).claim(),
        openPrices: PricesDatabase.open,
        initializeGlass: QuoinGlass.initialize,
        reportedErrors: reportedErrors,
        forcePlain: forcePlainBarAtStart,
      );

  final bool android;
  final Future<int?> Function() androidSdk;
  final Future<SharedPreferencesWithCache> Function() preferences;
  final Future<Directory> Function() supportDirectory;
  final QuoinDatabase Function() openDatabase;
  final Future<void> Function(QuoinDatabase, Directory) claimDevice;
  final PricesDatabase Function() openPrices;
  final Future<void> Function() initializeGlass;
  final int Function() reportedErrors;
  final bool forcePlain;
  final Duration glassTimeout;
  final Duration closeTimeout;
}

const _device = MethodChannel('dev.aritzmmartinez.quoin/device');

Future<int?> _androidSdk() async {
  if (!Platform.isAndroid) return null;
  try {
    return await _device
        .invokeMethod<int>('sdkInt')
        .timeout(const Duration(seconds: 2));
  } on Object {
    return null;
  }
}

sealed class StartupResult {
  const StartupResult({required this.androidSdk});

  final int? androidSdk;
}

final class StartupReady extends StartupResult {
  const StartupReady({
    required super.androidSdk,
    required this.preferences,
    required this.database,
    required this.prices,
    required this.support,
    required this.environment,
  });

  final SharedPreferencesWithCache preferences;
  final QuoinDatabase database;
  final PricesDatabase prices;
  final Directory support;
  final StartupEnvironment environment;
}

final class StartupFailed extends StartupResult {
  const StartupFailed({
    required super.androidSdk,
    required this.stage,
    required this.error,
    required this.stack,
    this.preferences,
  });

  final StartupStage stage;
  final Object error;
  final StackTrace stack;
  final SharedPreferencesWithCache? preferences;
}

class Startup {
  Startup(this.steps);

  final StartupSteps steps;

  QuoinDatabase? _database;

  Future<StartupResult> run() async {
    assert(_database == null, 'release() the previous connection first');
    final sdk = await _sdk();
    var stage = StartupStage.preferences;
    SharedPreferencesWithCache? prefs;
    try {
      prefs = await steps.preferences();
      stage = StartupStage.storage;
      final support = await steps.supportDirectory();
      stage = StartupStage.database;
      final database = _database = steps.openDatabase();
      try {
        await steps.claimDevice(database, support);
      } on Exception {
        // The app opens all the same; the next start tries again.
      }
      final prices = steps.openPrices();
      final shaders =
          !steps.forcePlain &&
          canUseShaders(android: steps.android, androidSdk: sdk);
      return StartupReady(
        androidSdk: sdk,
        preferences: prefs,
        database: database,
        prices: prices,
        support: support,
        environment: StartupEnvironment(
          android: steps.android,
          androidSdk: sdk,
          glassReady: shaders && await _initializeGlass(),
        ),
      );
    } on Object catch (error, stack) {
      return StartupFailed(
        androidSdk: sdk,
        stage: stage,
        error: error,
        stack: stack,
        preferences: prefs,
      );
    }
  }

  Future<bool> release() async {
    final database = _database;
    if (database == null) return true;
    try {
      await database.close().timeout(steps.closeTimeout);
    } on Object {
      return false;
    }
    _database = null;
    return true;
  }

  Future<int?> _sdk() async {
    try {
      return await steps.androidSdk();
    } on Object {
      return null;
    }
  }

  Future<bool> _initializeGlass() async {
    final before = steps.reportedErrors();
    try {
      await steps.initializeGlass().timeout(steps.glassTimeout);
    } on Object {
      return false;
    }
    return steps.reportedErrors() == before;
  }
}
