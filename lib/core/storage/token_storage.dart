import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  TokenStorage();

  static const FlutterSecureStorage _storage =
  FlutterSecureStorage();

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _usernameKey = 'username';
  static const String _roleKey = 'user_role';

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String username,
    required String role,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
    await _storage.write(key: _usernameKey, value: username);
    await _storage.write(key: _roleKey, value: role);
  }

  Future<String?> getAccessToken() async =>
      _storage.read(key: _accessTokenKey);

  Future<String?> getRefreshToken() async =>
      _storage.read(key: _refreshTokenKey);

  Future<String?> getUsername() async =>
      _storage.read(key: _usernameKey);

  Future<String?> getRole() async =>
      _storage.read(key: _roleKey);

  Future<void> clearSession() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _usernameKey);
    await _storage.delete(key: _roleKey);
  }
}
