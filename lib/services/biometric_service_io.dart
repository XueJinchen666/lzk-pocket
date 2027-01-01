import 'dart:io';

import 'package:local_auth/local_auth.dart';

/// 本机指纹 / 面容验证，只在 Android 上启用。
class BiometricService {
  static final LocalAuthentication _auth = LocalAuthentication();

  static bool get supported => Platform.isAndroid;

  static Future<bool> available() async {
    if (!supported) return false;
    try {
      if (!await _auth.isDeviceSupported()) return false;
      final biometrics = await _auth.getAvailableBiometrics();
      return biometrics.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate({
    String reason = '验证身份以解锁小金库',
  }) async {
    if (!supported) return false;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
