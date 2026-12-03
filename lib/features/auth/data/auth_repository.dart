import 'package:dio/dio.dart';

import '../models/login_response.dart';
import 'auth_api.dart';
import '../../../core/storage/token_storage.dart';

class AuthRepository {
  AuthRepository({AuthApi? authApi, TokenStorage? tokenStorage})
    : _authApi = authApi ?? AuthApi(),
      _tokenStorage = tokenStorage ?? TokenStorage();

  final AuthApi _authApi;
  final TokenStorage _tokenStorage;

  // Login and save the authentication session.
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async {
    final generation = _tokenStorage.beginNewSession();
    final loginResponse = await _authApi.login(
      username: username,
      password: password,
    );

    _validateResponse(loginResponse);

    await _tokenStorage.saveSession(
      accessToken: loginResponse.accessToken,
      refreshToken: loginResponse.refreshToken,
      tokenType: loginResponse.tokenType,
      username: loginResponse.username,
      role: loginResponse.effectiveRole,
      roles: loginResponse.roles,
      expiresAtEpochSeconds: _expiration(loginResponse.expiresIn),
      expectedGeneration: generation,
    );

    if (_tokenStorage.generation != generation) {
      throw const FormatException('Session changed during login.');
    }

    return loginResponse;
  }

  // Restore an existing locally stored session.
  Future<({String username, String role, List<String> roles})?>
  restoreSession() async {
    if (_tokenStorage.isInvalidated) return null;
    final generation = _tokenStorage.generation;
    final accessToken = await _tokenStorage.getAccessToken();
    final refreshToken = await _tokenStorage.getRefreshToken();
    final username = await _tokenStorage.getUsername();
    final role = await _tokenStorage.getRole();
    final roles = await _tokenStorage.getRoles();

    if (_tokenStorage.generation != generation) return null;

    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty ||
        username == null ||
        username.isEmpty ||
        roles.isEmpty) {
      if (_tokenStorage.generation == generation) {
        await _tokenStorage.clearSession(expectedGeneration: generation);
      }
      return null;
    }

    final expiresAt = await _tokenStorage.getExpiresAt();
    if (_tokenStorage.isInvalidated || _tokenStorage.generation != generation) {
      return null;
    }
    final expired =
        expiresAt == null ||
        DateTime.now().millisecondsSinceEpoch ~/ 1000 >= expiresAt;
    if (expired) {
      try {
        final refreshed = await refreshSession(expectedGeneration: generation);
        if (generation != _tokenStorage.generation) return null;
        return (
          username: refreshed.username,
          role: refreshed.effectiveRole,
          roles: refreshed.roles,
        );
      } on DioException catch (error) {
        if (error.response?.statusCode == 401 ||
            error.response?.statusCode == 403) {
          if (generation == _tokenStorage.generation) {
            await _tokenStorage.clearSession(expectedGeneration: generation);
          }
          return null;
        }
        // Keep the session on transient network/server errors. The next
        // protected request can retry refresh when connectivity returns.
      } on FormatException {
        if (generation == _tokenStorage.generation) {
          await _tokenStorage.clearSession(expectedGeneration: generation);
        }
        return null;
      } on TypeError {
        if (generation == _tokenStorage.generation) {
          await _tokenStorage.clearSession(expectedGeneration: generation);
        }
        return null;
      }
    }
    if (_tokenStorage.isInvalidated || _tokenStorage.generation != generation) {
      return null;
    }
    final activeRole = roles.contains('SUPER_ADMIN')
        ? 'SUPER_ADMIN'
        : role != null && roles.contains(role)
        ? role
        : roles.first;
    return (username: username, role: activeRole, roles: roles);
  }

  // Refresh access token and save the rotated refresh token.
  Future<LoginResponse> refreshSession({int? expectedGeneration}) async {
    final generation = expectedGeneration ?? _tokenStorage.generation;
    if (_tokenStorage.isInvalidated || generation != _tokenStorage.generation) {
      throw const FormatException('Session is no longer active.');
    }
    final refreshToken = await _tokenStorage.getRefreshToken();

    if (refreshToken == null ||
        refreshToken.isEmpty ||
        _tokenStorage.isInvalidated ||
        generation != _tokenStorage.generation) {
      throw const FormatException('Refresh token is missing.');
    }

    final response = await _authApi.refresh(refreshToken: refreshToken);

    if (_tokenStorage.isInvalidated || generation != _tokenStorage.generation) {
      throw const FormatException('Session changed during refresh.');
    }

    _validateResponse(response);

    await _tokenStorage.saveSession(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
      tokenType: response.tokenType,
      username: response.username,
      role: response.effectiveRole,
      roles: response.roles,
      expiresAtEpochSeconds: _expiration(response.expiresIn),
      expectedGeneration: generation,
    );

    if (_tokenStorage.generation != generation) {
      throw const FormatException('Session changed during refresh.');
    }

    return response;
  }

  // Clear locally stored authentication data.
  Future<void> logout() async {
    await _tokenStorage.clearSession();
  }

  int _expiration(int expiresIn) =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 + expiresIn;

  void _validateResponse(LoginResponse response) {
    if (response.accessToken.isEmpty ||
        response.refreshToken.isEmpty ||
        response.tokenType.isEmpty ||
        response.expiresIn <= 0 ||
        response.username.isEmpty ||
        response.roles.isEmpty ||
        response.roles.any((role) => role.isEmpty)) {
      throw const FormatException('Authentication response is incomplete.');
    }
  }
}
