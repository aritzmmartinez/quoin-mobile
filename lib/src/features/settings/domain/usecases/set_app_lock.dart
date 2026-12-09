import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';
import 'package:quoin/src/features/settings/domain/repositories/settings_repository.dart';
import 'package:quoin/src/features/settings/domain/usecases/unlock_app.dart';

class SetAppLock {
  const SetAppLock(this._settings, this._unlock);

  final SettingsRepository _settings;
  final UnlockApp _unlock;

  Future<Result<void>> turnOn(UnlockPrompt prompt) async {
    final passed = await _unlock(prompt);
    if (passed is Err<void>) return passed;
    return _settings.setAppLock(true);
  }

  Future<Result<void>> turnOff() => _settings.setAppLock(false);
}
