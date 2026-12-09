import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:quoin/src/features/settings/data/models/preferences_model.dart';
import 'package:quoin/src/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:quoin/src/features/settings/domain/entities/preferences.dart';

class _BrokenSource implements SettingsLocalDataSource {
  @override
  PreferencesModel read() => throw const StorageException('read');

  @override
  Future<void> writeTheme(String name) async =>
      throw const StorageException('write');

  @override
  Future<void> writeLanguage(String? code) async =>
      throw const StorageException('write');

  @override
  Future<void> writeKrakenPrices(bool on) async =>
      throw const StorageException('write');

  @override
  Future<void> writeAmountsHidden(bool on) async =>
      throw const StorageException('write');

  @override
  Future<void> writeAppLock(bool on) async =>
      throw const StorageException('write');

  @override
  Future<void> writeLockDelay(String name) async =>
      throw const StorageException('write');
}

void main() {
  test('unknown stored values follow the system', () {
    final prefs = const PreferencesModel(
      theme: 'sepia',
      language: 'fr',
    ).toEntity();
    expect(prefs.theme, ThemePreference.system);
    expect(prefs.language, LanguagePreference.system);
    expect(prefs.krakenPrices, isFalse);
    expect(prefs.amountsHidden, isFalse);
    expect(prefs.appLock, isFalse);
    expect(prefs.lockDelay, LockDelay.oneMinute);
  });

  test('an unknown lock delay falls back to one minute', () {
    expect(
      const PreferencesModel(lockDelay: 'never').toEntity().lockDelay,
      LockDelay.oneMinute,
    );
  });

  test('storage exceptions come back as StorageFailure', () async {
    final repository = SettingsRepositoryImpl(_BrokenSource());
    for (final result in [
      repository.get(),
      await repository.setTheme(ThemePreference.dark),
      await repository.setLanguage(LanguagePreference.en),
      await repository.setKrakenPrices(true),
      await repository.setAmountsHidden(true),
      await repository.setAppLock(true),
      await repository.setLockDelay(LockDelay.immediate),
    ]) {
      expect((result as Err).failure, isA<StorageFailure>());
    }
  });
}
