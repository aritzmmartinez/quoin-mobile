import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';

abstract interface class DeviceAuthRepository {
  Future<Result<bool>> hasLock();

  Future<Result<void>> authenticate(UnlockPrompt prompt);
}
