
import '../models/login_response.dart';
import 'auth_api.dart';
import '../../../core/storage/token_storage.dart';

class AuthRepository {
  final AuthApi _authApi = AuthApi();
  final TokenStorage _tokenStorage = TokenStorage();

  // Login and save the authentication session.
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async {
    final loginResponse = await _authApi.login(
      username: username,
      password: password,
    );

    if (loginResponse.roles.isEmpty) {
      throw const FormatException(
        'Login response does not contain any roles.',
      );
    }

    await _tokenStorage.saveSession(
      accessToken: loginResponse.accessToken,
      refreshToken: loginResponse.refreshToken,
      username: loginResponse.username,
      role: loginResponse.primaryRole,
    );

    return loginResponse;
  }

  // Restore an existing locally stored session.
  Future<({String username, String role})?> restoreSession() async {
    final accessToken = await _tokenStorage.getAccessToken();
    final refreshToken = await _tokenStorage.getRefreshToken();
    final username = await _tokenStorage.getUsername();
    final role = await _tokenStorage.getRole();

    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty ||
        username == null ||
        username.isEmpty ||
        role == null ||
        role.isEmpty) {
      await _tokenStorage.clearSession();
      return null;
    }

    return (
    username: username,
    role: role,
    );
  }

  // Refresh access token and save the rotated refresh token.
  Future<LoginResponse> refreshSession() async {
    final refreshToken = await _tokenStorage.getRefreshToken();

    if (refreshToken == null || refreshToken.isEmpty) {
      throw const FormatException(
        'Refresh token is missing.',
      );
    }

    final response = await _authApi.refresh(
      refreshToken: refreshToken,
    );

    if (response.roles.isEmpty) {
      throw const FormatException(
        'Refresh response does not contain any roles.',
      );
    }

    await _tokenStorage.saveSession(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
      username: response.username,
      role: response.primaryRole,
    );

    return response;
  }

  // Clear locally stored authentication data.
  Future<void> logout() async {
    await _tokenStorage.clearSession();
  }
}
