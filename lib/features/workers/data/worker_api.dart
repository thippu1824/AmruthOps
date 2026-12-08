
import 'package:dio/dio.dart';

import '../models/worker.dart';
import '../models/worker_page.dart';

class WorkerApi {
  WorkerApi(this._dio);

  final Dio _dio;

  Future<WorkerPage> list(
      WorkerQuery query, {
        String? gender,
        String? labourOrigin,
        bool? availableForDefaultTeam,
        DateTime? availableForWorkDate,
      }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/workers',
      queryParameters: {
        'page': query.page,
        'size': query.size,
        if (query.search.trim().isNotEmpty)
          'search': query.search.trim(),
        if (query.active != null) 'active': query.active,
        if (gender != null) 'gender': gender,
        if (labourOrigin != null) 'labourOrigin': labourOrigin,
        if (availableForDefaultTeam != null)
          'availableForDefaultTeam': availableForDefaultTeam,
        if (availableForWorkDate != null)
          'availableForWorkDate':
          '${availableForWorkDate.year.toString().padLeft(4, '0')}-'
              '${availableForWorkDate.month.toString().padLeft(2, '0')}-'
              '${availableForWorkDate.day.toString().padLeft(2, '0')}',
        'sortBy': query.sortBy,
        'direction': query.direction,
      },
    );

    return WorkerPage.fromJson(response.data!);
  }

  Future<Worker> get(int id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/workers/$id',
    );

    return Worker.fromJson(response.data!);
  }

  Future<Worker> create({
    required String employeeCode,
    required String workerName,
    String? mobileNumber,
    required String gender,
    required String labourOrigin,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/workers',
      data: _writeBody(
        employeeCode,
        workerName,
        mobileNumber,
        gender,
        labourOrigin,
      ),
    );

    return Worker.fromJson(response.data!);
  }

  Future<Worker> update({
    required int id,
    required String employeeCode,
    required String workerName,
    String? mobileNumber,
    required String gender,
    required String labourOrigin,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/workers/$id',
      data: _writeBody(
        employeeCode,
        workerName,
        mobileNumber,
        gender,
        labourOrigin,
      ),
    );

    return Worker.fromJson(response.data!);
  }

  Future<Worker> updateStatus({
    required int id,
    required bool active,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/workers/$id/status',
      data: {'active': active},
    );

    return Worker.fromJson(response.data!);
  }

  Map<String, dynamic> _writeBody(
      String employeeCode,
      String workerName,
      String? mobileNumber,
      String gender,
      String labourOrigin,
      ) =>
      {
        'employeeCode': employeeCode.trim(),
        'workerName': workerName.trim(),
        'mobileNumber': mobileNumber?.trim().isEmpty == true
            ? null
            : mobileNumber?.trim(),
        'gender': gender,
        'labourOrigin': labourOrigin,
      };
}
