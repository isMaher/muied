import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

abstract class LockService {
  Future<bool> isAvailable();
  Future<bool> authenticate(String reason);
}

/// Fingerprint/face with a device PIN or pattern fallback.
class LocalAuthLockService implements LockService {
  LocalAuthLockService([LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  /// True only when the phone can actually authenticate: a screen lock
  /// (PIN, pattern, passcode) is set or a biometric is enrolled. Android's
  /// isDeviceSupported means "device secure or biometric enrolled"; iOS's
  /// means a passcode is set. Biometric hardware alone is not enough.
  @override
  Future<bool> isAvailable() async {
    try {
      if (await _auth.isDeviceSupported()) return true;
      if (!await _auth.canCheckBiometrics) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason);
    } catch (_) {
      return false;
    }
  }
}

final lockServiceProvider =
    Provider<LockService>((ref) => LocalAuthLockService());
