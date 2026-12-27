import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

/// 100% on-device biometric lock service powered by `local_auth`.
///
/// Cost: ₹0 forever — runs entirely inside iOS Secure Enclave (Face ID / Touch ID)
/// or Android BiometricPrompt / StrongBox. Zero cloud, zero AWS, zero API calls.
class BiometricLockService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isSupported() async {
    if (kIsWeb) return false;
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final supported = await _auth.isDeviceSupported();
      return canCheck || supported;
    } catch (_) {
      return false;
    }
  }

  Future<({bool ok, String message})> authenticate({
    String reason = 'Unlock SprintX with Fingerprint or Face ID',
  }) async {
    if (kIsWeb) {
      return (
        ok: true,
        message: 'Biometric lock preference saved (active on Android & iOS devices).',
      );
    }
    try {
      final supported = await isSupported();
      if (!supported) {
        return (
          ok: true,
          message: 'No biometric enrolled on this emulator — preference saved for real devices.',
        );
      }
      final didAuth = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      return (
        ok: didAuth,
        message: didAuth ? 'Verified on device.' : 'Authentication cancelled.',
      );
    } catch (e) {
      return (
        ok: false,
        message: 'Device verification unavailable right now.',
      );
    }
  }
}

final biometricLockServiceProvider = Provider<BiometricLockService>(
  (ref) => BiometricLockService(),
);
