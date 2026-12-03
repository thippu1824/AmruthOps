import 'dart:convert';
import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStorageDriver {
  Future<String?> read({required String key});

  Future<void> write({required String key, required String value});

  Future<void> delete({required String key});
}

class _FlutterSecureStorageDriver implements TokenStorageDriver {
  _FlutterSecureStorageDriver(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read({required String key}) => _storage.read(key: key);

  @override
  Future<void> write({required String key, required String value}) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete({required String key}) => _storage.delete(key: key);
}

class TokenStorage {
  TokenStorage({TokenStorageDriver? storage})
    : _storage =
          storage ?? _FlutterSecureStorageDriver(const FlutterSecureStorage());

  final TokenStorageDriver _storage;

  static const String _sessionKey = 'auth_session';
  static int _generation = 0;
  static bool _invalidated = false;
  static Future<void> _writeQueue = Future<void>.value();

  int get generation => _generation;
  bool get isInvalidated => _invalidated;

  int beginNewSession() {
    _generation++;
    _invalidated = false;
    return _generation;
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeQueue = _writeQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _usernameKey = 'username';
  static const String _roleKey = 'user_role';

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String tokenType = 'Bearer',
    required String username,
    required String role,
    List<String>? roles,
    int? expiresAtEpochSeconds,
    int? expectedGeneration,
  }) async {
    // One secure-storage value prevents a rotated refresh token from being
    // paired with stale fields if the app stops during persistence.
    await _serialize(() async {
      if (_invalidated ||
          (expectedGeneration != null && expectedGeneration != _generation)) {
        return;
      }
      await _storage.write(
        key: _sessionKey,
        value: jsonEncode({
          'accessToken': accessToken,
          'refreshToken': refreshToken,
          'tokenType': tokenType,
          'username': username,
          'role': role,
          'roles': roles ?? [role],
          'expiresAt': expiresAtEpochSeconds,
        }),
      );
      await _deleteLegacyValues();
    });
  }

  Future<Map<String, dynamic>?> _readSession() async {
    return _serialize(() async {
      if (_invalidated) return null;

      final session = await _storage.read(key: _sessionKey);
      if (_invalidated) return null;
      if (session != null) {
        try {
          final decoded = jsonDecode(session);
          return decoded is Map<String, dynamic> ? decoded : null;
        } on FormatException {
          return null;
        }
      }

      // Migrate sessions written by earlier app versions.
      final accessToken = await _storage.read(key: _accessTokenKey);
      if (_invalidated) return null;
      final refreshToken = await _storage.read(key: _refreshTokenKey);
      if (_invalidated) return null;
      final username = await _storage.read(key: _usernameKey);
      if (_invalidated) return null;
      final role = await _storage.read(key: _roleKey);
      if (_invalidated) return null;
      if (accessToken == null &&
          refreshToken == null &&
          username == null &&
          role == null) {
        return null;
      }
      return {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'username': username,
        'role': role,
      };
    });
  }

  Future<String?> getAccessToken() async =>
      (await _readSession())?['accessToken'] as String?;

  Future<String?> getRefreshToken() async =>
      (await _readSession())?['refreshToken'] as String?;

  Future<String?> getTokenType() async =>
      (await _readSession())?['tokenType'] as String? ?? 'Bearer';

  Future<String?> getUsername() async =>
      (await _readSession())?['username'] as String?;

  Future<String?> getRole() async => (await _readSession())?['role'] as String?;

  Future<List<String>> getRoles() async {
    final session = await _readSession();
    final storedRoles = session?['roles'];
    if (storedRoles is List) {
      final roles = storedRoles
          .whereType<String>()
          .where((role) => role.trim().isNotEmpty)
          .toSet()
          .toList(growable: false);
      if (roles.isNotEmpty) return roles;
    }

    // Existing session records and legacy individual keys contain one role.
    final legacyRole = session?['role'];
    return legacyRole is String && legacyRole.trim().isNotEmpty
        ? [legacyRole]
        : const [];
  }

  Future<int?> getExpiresAt() async =>
      (await _readSession())?['expiresAt'] as int?;

  Future<void> clearSession({int? expectedGeneration}) async {
    if (expectedGeneration != null && expectedGeneration != _generation) {
      return;
    }
    _generation++;
    _invalidated = true;
    await _serialize(() async {
      await _storage.delete(key: _sessionKey);
      await _deleteLegacyValues();
    });
  }

  Future<void> _deleteLegacyValues() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _usernameKey);
    await _storage.delete(key: _roleKey);
  }
}
