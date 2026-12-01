import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/settings/data/datasources/device_auth_datasource.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';
import 'package:quoin/src/features/settings/domain/repositories/device_auth_repository.dart';

class DeviceAuthRepositoryImpl implements DeviceAuthRepository {
  const DeviceAuthRepositoryImpl(this._source);

  final DeviceAuthDataSource _source;

  @override
  Future<Result<bool>> hasLock() async {
    try {
      return Ok(await _source.hasLock());
    } on DeviceAuthException catch (e) {
      return Err(_failure(e.problem));
    }
  }

  @override
  Future<Result<void>> authenticate(UnlockPrompt prompt) async {
    try {
      await _source.authenticate(prompt);
      return const Ok(null);
    } on DeviceAuthException catch (e) {
      return Err(_failure(e.problem));
    }
  }

  static DeviceAuthFailure _failure(DeviceAuthProblem problem) =>
      switch (problem) {
        DeviceAuthProblem.noLock => const NoDeviceLockFailure(),
        DeviceAuthProblem.cancelled => const AuthCancelledFailure(),
        DeviceAuthProblem.lockedOut => const AuthLockedOutFailure(),
        DeviceAuthProblem.other => const AuthUnavailableFailure(),
      };
}
