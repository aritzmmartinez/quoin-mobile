import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/settings/domain/repositories/settings_repository.dart';

class SetAmountsHidden {
  const SetAmountsHidden(this._repository);

  final SettingsRepository _repository;

  Future<Result<void>> call(bool on) => _repository.setAmountsHidden(on);
}
