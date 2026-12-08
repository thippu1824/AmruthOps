
import 'package:dio/dio.dart';

import '../models/app_user.dart';
import '../models/user_page.dart';

class UserApi {
  UserApi(this._dio);

  final Dio _dio;

  Future<UserPage> list(UserQuery query, {int? plantId,}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/users',
      queryParameters: {
        'page': query.page,
        'size': query.size,
        if (query.search.trim().isNotEmpty) 'search': query.search.trim(),
        if (query.role != null) 'role': query.role,
        if (query.active != null) 'active': query.active,
        if (plantId != null) 'plantId': plantId,
        'sortBy': query.sortBy,
        'direction': query.direction,
      },
    );

    return UserPage.fromJson(response.data!);
  }

  Future<AppUser> get(int id) async {
    final response = await _dio.get<Map<String, dynamic>>('/users/$id');
    return AppUser.fromJson(response.data!);
  }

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
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users',
      data: {
        'username': username.trim(),
        'displayName': displayName.trim(),
        'employeeCode': employeeCode.trim(),
        'phoneNumber': phoneNumber.trim(),
        'gender': gender,
        'email': email.trim().toLowerCase(),
        'password': password,
        'roles': roles.toSet().toList(growable: false),
        'active': active,
      },
    );

    return AppUser.fromJson(response.data!);
  }

  Future<AppUser> updateProfile({
    required int id,
    required String displayName,
    required String employeeCode,
    required String phoneNumber,
    required String gender,
    required String email,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/users/$id',
      data: {
        'displayName': displayName.trim(),
        'employeeCode': employeeCode.trim(),
        'phoneNumber': phoneNumber.trim(),
        'gender': gender,
        'email': email.trim().toLowerCase(),
      },
    );

    return AppUser.fromJson(response.data!);
  }

  Future<AppUser> updateRoles({
    required int id,
    required List<String> roles,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/users/$id/roles',
      data: {'roles': roles.toSet().toList(growable: false)},
    );

    return AppUser.fromJson(response.data!);
  }

  Future<AppUser> updateStatus({
    required int id,
    required bool active,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/users/$id/status',
      data: {'active': active},
    );

    return AppUser.fromJson(response.data!);
  }

  Future<void> resetPassword({
    required int id,
    required String password,
  }) async {
    await _dio.patch<void>(
      '/users/$id/password',
      data: {'newPassword': password},
    );
  }
}
