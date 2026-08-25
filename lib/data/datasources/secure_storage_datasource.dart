import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageDatasource {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const String _authTokenKey = 'pos_auth_token';
  static const String _activeCashierIdKey = 'pos_active_cashier_id';

  Future<void> saveAuthToken(String token) async {
    await _storage.write(key: _authTokenKey, value: token);
  }

  Future<String?> getAuthToken() async {
    return await _storage.read(key: _authTokenKey);
  }

  Future<void> saveActiveCashierId(String userId) async {
    await _storage.write(key: _activeCashierIdKey, value: userId);
  }

  Future<String?> getActiveCashierId() async {
    return await _storage.read(key: _activeCashierIdKey);
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _authTokenKey);
    await _storage.delete(key: _activeCashierIdKey);
  }
}
