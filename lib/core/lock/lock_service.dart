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

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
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
