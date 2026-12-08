
import 'package:dio/dio.dart';

import '../models/app_user.dart';
import '../models/user_page.dart';
import 'user_api.dart';

class UserRepositoryException implements Exception {
  const UserRepositoryException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  factory UserRepositoryException.fromDio(DioException error) {
    final response = error.response;
    final data = response?.data;

    if (data is Map) {
      final rawFieldErrors = data['fieldErrors'];
      final fieldErrors = <String, String>{};

      if (rawFieldErrors is Map) {
        rawFieldErrors.forEach((key, value) {
          if (key is String && value is String) {
            fieldErrors[key] = value;
          }
        });
      }

      final message = data['message'];

      if (message is String && message.trim().isNotEmpty) {
        return UserRepositoryException(
          message: message,
          statusCode: response?.statusCode,
          fieldErrors: fieldErrors,
        );
      }
    }

    return UserRepositoryException(
      message: response == null
          ? 'Unable to connect to the server. Check your connection and try again.'
          : 'The server could not complete this request. Please try again.',
      statusCode: response?.statusCode,
    );
  }

  @override
  String toString() => message;
}

class UserRepository {
  UserRepository(this._api);

  final UserApi _api;

  Future<UserPage> list(
      UserQuery query, {
        int? plantId,
      }) =>
      _run(
            () => _api.list(
          query,
          plantId: plantId,
        ),
      );

  Future<AppUser> get(int id) =>
      _run(() => _api.get(id));

  Future<AppUser> create({
    required String username,
    required String displayName,
    required String employeeCode,
    required String phoneNumber,
    required String gender,
    required String email,
    required String password,
    required List<String> roles,
    required bool active,
  }) =>
      _run(
            () => _api.create(
          username: username,
          displayName: displayName,
          employeeCode: employeeCode,
          phoneNumber: phoneNumber,
          gender: gender,
          email: email,
          password: password,
          roles: roles,
          active: active,
        ),
      );

  Future<AppUser> updateProfile({
    required int id,
    required String displayName,
    required String employeeCode,
    required String phoneNumber,
    required String gender,
    required String email,
  }) =>
      _run(
            () => _api.updateProfile(
          id: id,
          displayName: displayName,
          employeeCode: employeeCode,
          phoneNumber: phoneNumber,
          gender: gender,
          email: email,
        ),
      );

  Future<AppUser> updateRoles({
    required int id,
    required List<String> roles,
  }) =>
      _run(() => _api.updateRoles(id: id, roles: roles));

  Future<AppUser> updateStatus({
    required int id,
    required bool active,
  }) =>
      _run(() => _api.updateStatus(id: id, active: active));

  Future<void> resetPassword({
    required int id,
    required String password,
  }) =>
      _run(() => _api.resetPassword(id: id, password: password));

  Future<T> _run<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on DioException catch (error) {
      throw UserRepositoryException.fromDio(error);
    }
  }
}
