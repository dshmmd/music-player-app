import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Non-sensitive preferences only. Tokens never go here (see Session).
class Settings extends ChangeNotifier {
  Settings._();
  static final instance = Settings._();

  late SharedPreferences _prefs;

  Future<void> load() async => _prefs = await SharedPreferences.getInstance();

  bool get onboardingSeen => _prefs.getBool('onboarding_seen') ?? false;

  Future<void> markOnboardingSeen() => _prefs.setBool('onboarding_seen', true);

  ThemeMode get themeMode => (_prefs.getBool('dark') ?? true) ? ThemeMode.dark : ThemeMode.light;

  Future<void> setDark(bool dark) async {
    await _prefs.setBool('dark', dark);
    notifyListeners();
  }
}
