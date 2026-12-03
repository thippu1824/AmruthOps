
import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../models/login_response.dart';

class AuthApi {
  final Dio _dio = DioClient.instance;

  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async {
    final response = await _dio.post(
      '/auth/login',
      data: {
        'username': username,
        'password': password,
      },
    );

    return LoginResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<LoginResponse> refresh({
    required String refreshToken,
  }) async {
    final response = await _dio.post(
      '/auth/refresh',
      data: {
        'refreshToken': refreshToken,
      },
    );

    return LoginResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
