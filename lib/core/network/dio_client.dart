import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';
import '../../features/auth/models/login_response.dart';

class DioClient {
  DioClient._();

  static final Dio instance = _createDio();

  static void Function()? onSessionExpired;
  static void Function(List<String> roles)? onSessionRolesRefreshed;
  static int _handlerId = 0;

  static int registerSessionExpiredHandler(
    void Function() handler, {
    void Function(List<String> roles)? onRolesRefreshed,
  }) {
    final id = ++_handlerId;
    onSessionExpired = handler;
    onSessionRolesRefreshed = onRolesRefreshed;
    return id;
  }

  static void unregisterSessionExpiredHandler(
    int id,
    void Function() handler, {
    void Function(List<String> roles)? onRolesRefreshed,
  }) {
    if (_handlerId == id && identical(onSessionExpired, handler)) {
      onSessionExpired = null;
      if (identical(onSessionRolesRefreshed, onRolesRefreshed)) {
        onSessionRolesRefreshed = null;
      }
    }
  }

  static Dio _createDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        sendTimeout: ApiConfig.sendTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(AuthInterceptor());

    return dio;
  }
}

class AuthInterceptor extends Interceptor {
  AuthInterceptor({TokenStorage? tokenStorage, Dio? refreshDio, this.retryDio})
    : _tokenStorage = tokenStorage ?? TokenStorage(),
      _refreshDio = refreshDio ?? _newRefreshDio();

  final TokenStorage _tokenStorage;
  // Separate client: refresh requests must not enter this interceptor.
  final Dio _refreshDio;
  final Dio? retryDio;

  static Dio _newRefreshDio() => Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  Future<String?>? _refreshFuture;

  static const String _retriedKey = 'auth_request_retried';
  static const String _generationKey = 'auth_session_generation';

  bool _isAuthenticationEndpoint(String path) {
    return path.endsWith('/auth/login') || path.endsWith('/auth/refresh');
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      options.extra.putIfAbsent(_generationKey, () => _tokenStorage.generation);
      if (!_isAuthenticationEndpoint(options.path)) {
        final accessToken = await _tokenStorage.getAccessToken();

        if (accessToken != null && accessToken.isNotEmpty) {
          final tokenType = await _tokenStorage.getTokenType() ?? 'Bearer';
          options.headers['Authorization'] = '$tokenType $accessToken';
        }
      }
      handler.next(options);
    } catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;

    // Only handle 401 responses from protected API requests.
    if (err.response?.statusCode != 401 ||
        _isAuthenticationEndpoint(request.path) ||
        request.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    try {
      final requestGeneration = request.extra[_generationKey] as int?;
      if (requestGeneration != null &&
          requestGeneration != _tokenStorage.generation) {
        handler.next(err);
        return;
      }

      final storedAccessToken = await _tokenStorage.getAccessToken();
      final failedToken = request.headers['Authorization'] as String?;
      final currentHeader = storedAccessToken == null
          ? null
          : '${await _tokenStorage.getTokenType() ?? 'Bearer'} $storedAccessToken';
      final newAccessToken =
          currentHeader != null && currentHeader != failedToken
          ? storedAccessToken
          : await _refreshAccessToken();

      if (newAccessToken == null || newAccessToken.isEmpty) {
        handler.next(err);
        return;
      }

      if (requestGeneration != null &&
          requestGeneration != _tokenStorage.generation) {
        handler.next(err);
        return;
      }
      request.headers['Authorization'] =
          currentHeader != null && currentHeader != failedToken
          ? currentHeader
          : '${await _tokenStorage.getTokenType() ?? 'Bearer'} $newAccessToken';
      request.extra[_retriedKey] = true;

      final response = await (retryDio ?? DioClient.instance).fetch<dynamic>(
        request,
      );

      handler.resolve(response);
    } catch (retryError) {
      handler.next(retryError is DioException ? retryError : err);
    }
  }

  Future<String?> _refreshAccessToken() async {
    // Reuse an existing refresh operation if another request started one.
    if (_refreshFuture != null) {
      return _refreshFuture!;
    }

    final future = _performRefresh();
    _refreshFuture = future;

    try {
      return await future;
    } finally {
      _refreshFuture = null;
    }
  }

  Future<String?> _performRefresh() async {
    final generation = _tokenStorage.generation;
    if (_tokenStorage.isInvalidated) return null;
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();

      if (_tokenStorage.isInvalidated ||
          _tokenStorage.generation != generation) {
        return null;
      }

      if (refreshToken == null || refreshToken.isEmpty) {
        await _expireSession(generation);
        return null;
      }

      final response = await _refreshDio.post(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        await _expireSession(generation);
        return null;
      }
      final loginResponse = LoginResponse.fromJson(data);
      if (loginResponse.accessToken.isEmpty ||
          loginResponse.refreshToken.isEmpty ||
          loginResponse.tokenType.isEmpty ||
          loginResponse.username.isEmpty ||
          loginResponse.expiresIn <= 0 ||
          loginResponse.roles.isEmpty ||
          loginResponse.roles.any((role) => role.isEmpty)) {
        await _expireSession(generation);
        return null;
      }

      if (_tokenStorage.isInvalidated ||
          _tokenStorage.generation != generation) {
        return null;
      }

      await _tokenStorage.saveSession(
        accessToken: loginResponse.accessToken,
        refreshToken: loginResponse.refreshToken,
        tokenType: loginResponse.tokenType,
        username: loginResponse.username,
        role: loginResponse.effectiveRole,
        roles: loginResponse.roles,
        expiresAtEpochSeconds:
            DateTime.now().millisecondsSinceEpoch ~/ 1000 +
            loginResponse.expiresIn,
        expectedGeneration: generation,
      );

      if (_tokenStorage.isInvalidated ||
          _tokenStorage.generation != generation) {
        return null;
      }
      DioClient.onSessionRolesRefreshed?.call(loginResponse.roles);
      return loginResponse.accessToken;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 ||
          error.response?.statusCode == 403) {
        await _expireSession(generation);
      }
      // Preserve the session for network errors and server failures.
      return null;
    } on FormatException {
      await _expireSession(generation);
      return null;
    } on TypeError {
      await _expireSession(generation);
      return null;
    } catch (_) {
      // Secure storage or other transient errors must not destroy credentials.
      return null;
    }
  }

  Future<void> _expireSession(int generation) async {
    if (_tokenStorage.isInvalidated || _tokenStorage.generation != generation) {
      return;
    }
    await _tokenStorage.clearSession(expectedGeneration: generation);
    if (_tokenStorage.generation == generation + 1) {
      DioClient.onSessionExpired?.call();
    }
  }
}
