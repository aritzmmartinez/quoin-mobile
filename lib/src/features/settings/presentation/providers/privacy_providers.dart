import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';
import 'package:quoin/src/features/settings/domain/entities/preferences.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';
import 'package:quoin/src/features/settings/domain/repositories/device_auth_repository.dart';
import 'package:quoin/src/features/settings/domain/usecases/set_amounts_hidden.dart';
import 'package:quoin/src/features/settings/domain/usecases/set_app_lock.dart';
import 'package:quoin/src/features/settings/domain/usecases/set_lock_delay.dart';
import 'package:quoin/src/features/settings/domain/usecases/unlock_app.dart';
import 'package:quoin/src/features/settings/presentation/providers/settings_providers.dart';

final deviceAuthRepositoryProvider = Provider<DeviceAuthRepository>(
  (ref) => throw UnimplementedError('deviceAuthRepositoryProvider not bound'),
);

final unlockAppProvider = Provider(
  (ref) => UnlockApp(ref.watch(deviceAuthRepositoryProvider)),
);
final setAppLockProvider = Provider(
  (ref) => SetAppLock(
    ref.watch(settingsRepositoryProvider),
    ref.watch(unlockAppProvider),
  ),
);
final setLockDelayProvider = Provider(
  (ref) => SetLockDelay(ref.watch(settingsRepositoryProvider)),
);
final setAmountsHiddenProvider = Provider(
  (ref) => SetAmountsHidden(ref.watch(settingsRepositoryProvider)),
);

Preferences? _stored(Ref ref) => switch (ref.read(getPreferencesProvider)()) {
  Ok(:final value) => value,
  Err() => null,
};

final amountsHiddenProvider = NotifierProvider<AmountsHiddenController, bool>(
  AmountsHiddenController.new,
);

class AmountsHiddenController extends Notifier<bool> {
  @override
  bool build() => _stored(ref)?.amountsHidden ?? false;

  Future<Result<void>> set(bool on) async {
    state = on;
    final result = await ref.read(setAmountsHiddenProvider)(on);
    if (result is Err<void> && ref.mounted) state = !on;
    return result;
  }
}

typedef AppLockSettings = ({bool on, LockDelay delay});

final appLockSettingsProvider =
    NotifierProvider<AppLockSettingsController, AppLockSettings>(
      AppLockSettingsController.new,
    );

class AppLockSettingsController extends Notifier<AppLockSettings> {
  @override
  AppLockSettings build() {
    final stored = _stored(ref);
    return (
      on: stored?.appLock ?? false,
      delay: stored?.lockDelay ?? LockDelay.oneMinute,
    );
  }

  Future<Result<void>> turnOn(UnlockPrompt prompt) async {
    final result = await ref
        .read(lockProvider.notifier)
        .ownActivity(() => ref.read(setAppLockProvider).turnOn(prompt));
    if (result is Ok<void> && ref.mounted) {
      state = (on: true, delay: state.delay);
    }
    return result;
  }

  Future<Result<void>> turnOff() async {
    final result = await ref.read(setAppLockProvider).turnOff();
    if (result is Ok<void> && ref.mounted) {
      state = (on: false, delay: state.delay);
    }
    return result;
  }

  Future<Result<void>> setDelay(LockDelay delay) async {
    final before = state.delay;
    state = (on: state.on, delay: delay);
    final result = await ref.read(setLockDelayProvider)(delay);
    if (result is Err<void> && ref.mounted) {
      state = (on: state.on, delay: before);
    }
    return result;
  }
}

sealed class AppLockState {
  const AppLockState();
}

final class Unlocked extends AppLockState {
  const Unlocked({this.lockRemoved = false});

  final bool lockRemoved;
}

final class Covered extends AppLockState {
  const Covered(this.since);

  final DateTime since;
}

final class Veiled extends AppLockState {
  const Veiled(this.since);

  final DateTime since;
}

final class Locked extends AppLockState {
  const Locked({this.asking = false, this.failure});

  final bool asking;
  final DeviceAuthFailure? failure;
}

final lockProvider = NotifierProvider<LockController, AppLockState>(
  LockController.new,
);

const ownActivityLimit = Duration(minutes: 5);

class LockController extends Notifier<AppLockState> {
  Completer<void>? _opened;
  var _asking = false;
  var _own = 0;

  @override
  AppLockState build() =>
      ref.read(appLockSettingsProvider).on ? const Locked() : const Unlocked();

  Future<void> get opened => state is Unlocked
      ? Future.value()
      : (_opened ??= Completer<void>()).future;

  void _set(AppLockState next) {
    state = next;
    if (next is Unlocked) {
      _opened?.complete();
      _opened = null;
    }
  }

  Future<T> ownActivity<T>(Future<T> Function() open) async {
    _own += 1;
    try {
      return await open();
    } finally {
      _own -= 1;
    }
  }

  void leave() {
    if (state is! Unlocked || !ref.read(appLockSettingsProvider).on) return;
    final now = ref.read(nowProvider)();
    _set(_own > 0 ? Veiled(now) : Covered(now));
  }

  bool back() {
    final now = ref.read(nowProvider)();
    if (state case Veiled(:final since)) {
      final delay = ref.read(appLockSettingsProvider).delay.duration;
      final limit = delay > ownActivityLimit ? delay : ownActivityLimit;
      if (now.difference(since) < limit) {
        _set(const Unlocked());
        return false;
      }
      _set(const Locked());
      return true;
    }
    if (state case Covered(:final since)) {
      final away = now.difference(since);
      if (away < ref.read(appLockSettingsProvider).delay.duration) {
        _set(const Unlocked());
        return false;
      }
      _set(const Locked());
      return true;
    }
    return false;
  }

  Future<void> unlock(UnlockPrompt prompt) async {
    if (_asking || state is! Locked) return;
    _asking = true;
    _set(const Locked(asking: true));
    final result = await ownActivity(() => ref.read(unlockAppProvider)(prompt));
    _asking = false;
    if (!ref.mounted) return;
    switch (result) {
      case Ok():
        _set(const Unlocked());
      case Err(failure: NoDeviceLockFailure()):
        await ref.read(appLockSettingsProvider.notifier).turnOff();
        if (!ref.mounted) return;
        _set(const Unlocked(lockRemoved: true));
      case Err(failure: AuthCancelledFailure()):
        _set(const Locked());
      case Err(failure: final DeviceAuthFailure failure):
        _set(Locked(failure: failure));
      case Err():
        _set(const Locked(failure: AuthUnavailableFailure()));
    }
  }
}
