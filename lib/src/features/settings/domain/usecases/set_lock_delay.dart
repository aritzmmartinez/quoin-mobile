import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/settings/domain/entities/preferences.dart';
import 'package:quoin/src/features/settings/domain/repositories/settings_repository.dart';

class SetLockDelay {
  const SetLockDelay(this._repository);

  final SettingsRepository _repository;

  Future<Result<void>> call(LockDelay delay) => _repository.setLockDelay(delay);
}
