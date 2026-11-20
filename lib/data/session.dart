import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds the JWT pair. Tokens live only in encrypted secure storage
/// (Android Keystore), never in SharedPreferences.
class Session extends ChangeNotifier {
  Session._();
  static final instance = Session._();

  final _storage = const FlutterSecureStorage();
  String? access;
  String? refresh;

  bool get isLoggedIn => refresh != null;

  Future<void> load() async {
    access = await _storage.read(key: 'access');
    refresh = await _storage.read(key: 'refresh');
  }

  Future<void> save(String access, String refresh) async {
    this.access = access;
    this.refresh = refresh;
    await _storage.write(key: 'access', value: access);
    await _storage.write(key: 'refresh', value: refresh);
    notifyListeners();
  }

  Future<void> clear() async {
    access = refresh = null;
    await _storage.delete(key: 'access');
    await _storage.delete(key: 'refresh');
    notifyListeners();
  }
}
