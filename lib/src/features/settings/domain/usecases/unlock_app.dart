import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';
import 'package:quoin/src/features/settings/domain/repositories/device_auth_repository.dart';

class UnlockApp {
  const UnlockApp(this._auth);

  final DeviceAuthRepository _auth;

  Future<Result<void>> call(UnlockPrompt prompt) async {
    switch (await _auth.hasLock()) {
      case Ok(value: false):
        return const Err(NoDeviceLockFailure());
      case Err(:final failure):
        return Err(failure);
      case Ok():
        return _auth.authenticate(prompt);
    }
  }
}
