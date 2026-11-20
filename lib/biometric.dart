import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fingerprint / face unlock, opt-in from the profile screen.
class Biometric {
  static final _auth = LocalAuthentication();
  static const _key = 'biometric_enabled';

  static Future<bool> get available async => await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;

  static Future<bool> get enabled async => (await SharedPreferences.getInstance()).getBool(_key) ?? false;

  static Future<void> setEnabled(bool v) async => (await SharedPreferences.getInstance()).setBool(_key, v);

  static Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: true);
    } on PlatformException {
      return false;
    } on LocalAuthException {
      return false;
    }
  }
}
