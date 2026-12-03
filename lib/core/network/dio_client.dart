
import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';

class DioClient {
  DioClient._();

  static final Dio instance = _createDio();

  static void Function()? onSessionExpired;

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
  final TokenStorage _tokenStorage = TokenStorage();

  // Separate client: refresh requests must not enter this interceptor.
  final Dio _refreshDio = Dio(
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

  bool _isAuthenticationEndpoint(String path) {
    return path.endsWith('/auth/login') ||
        path.endsWith('/auth/refresh');
  }

  @override
  void onRequest(
      RequestOptions options,
      RequestInterceptorHandler handler,
      ) async {
    try {
      if (!_isAuthenticationEndpoint(options.path)) {
        final accessToken = await _tokenStorage.getAccessToken();

        if (accessToken != null && accessToken.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $accessToken';
        }
      }

      handler.next(options);
    } catch (e) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: e,
        ),
      );
    }
  }

  @override
  void onError(
      DioException err,
      ErrorInterceptorHandler handler,
      ) async {
    final request = err.requestOptions;

    // Only handle 401 responses from protected API requests.
    if (err.response?.statusCode != 401 ||
        _isAuthenticationEndpoint(request.path) ||
        request.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    try {
      final newAccessToken = await _refreshAccessToken();

      if (newAccessToken == null || newAccessToken.isEmpty) {
        handler.next(err);
        return;
      }

      request.headers['Authorization'] = 'Bearer $newAccessToken';
      request.extra[_retriedKey] = true;

      final response = await DioClient.instance.fetch<dynamic>(request);

      handler.resolve(response);
    } catch (_) {
      handler.next(err);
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
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        await _tokenStorage.clearSession();
        return null;
      }

      final response = await _refreshDio.post(
        '/auth/refresh',
        data: {
          'refreshToken': refreshToken,
        },
      );

      final data = response.data as Map<String, dynamic>;

      final accessToken = data['accessToken'] as String?;
      final newRefreshToken = data['refreshToken'] as String?;
      final tokenType = data['tokenType'] as String?;
      final username = data['username'] as String?;
      final roles = data['roles'] as List?;

      if (accessToken == null ||
          accessToken.isEmpty ||
          newRefreshToken == null ||
          newRefreshToken.isEmpty ||
          tokenType == null ||
          username == null ||
          roles == null ||
          roles.isEmpty) {
        await _tokenStorage.clearSession();
        return null;
      }

      await _tokenStorage.saveSession(
        accessToken: accessToken,
        refreshToken: newRefreshToken,
        username: username,
        role: roles.first.toString(),
      );

      return accessToken;
    } catch (_) {
      await _tokenStorage.clearSession();

      DioClient.onSessionExpired?.call();

      return null;
    }
  }
}
