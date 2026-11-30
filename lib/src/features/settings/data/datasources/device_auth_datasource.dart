import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';

final deviceAuthDataSourceProvider = Provider<DeviceAuthDataSource>(
  (ref) => DeviceAuthDataSource(LocalAuthentication()),
);

class DeviceAuthDataSource {
  const DeviceAuthDataSource(this._auth);

  final LocalAuthentication _auth;

  Future<bool> hasLock() async {
    try {
      return await _auth.isDeviceSupported();
    } on Exception catch (e) {
      throw DeviceAuthException(DeviceAuthProblem.other, e);
    }
  }

  Future<void> authenticate(UnlockPrompt prompt) async {
    final bool passed;
    try {
      passed = await _auth.authenticate(
        localizedReason: prompt.reason,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: prompt.title,
            signInHint: prompt.hint,
            cancelButton: prompt.cancel,
          ),
        ],
      );
    } on LocalAuthException catch (e) {
      throw DeviceAuthException(switch (e.code) {
        LocalAuthExceptionCode.noCredentialsSet => DeviceAuthProblem.noLock,
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.userRequestedFallback =>
          DeviceAuthProblem.cancelled,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => DeviceAuthProblem.lockedOut,
        _ => DeviceAuthProblem.other,
      }, e);
    } on Exception catch (e) {
      throw DeviceAuthException(DeviceAuthProblem.other, e);
    }
    if (!passed) throw const DeviceAuthException(DeviceAuthProblem.cancelled);
  }
}
