
import 'package:dio/dio.dart';

import '../models/worker.dart';
import '../models/worker_page.dart';
import 'worker_api.dart';

class WorkerRepositoryException implements Exception {
  const WorkerRepositoryException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  factory WorkerRepositoryException.fromDio(DioException error) {
    final response = error.response;
    final data = response?.data;

    if (data is Map) {
      final body = Map<String, dynamic>.from(data);
      final rawFieldErrors = body['fieldErrors'];
      final fieldErrors = <String, String>{};

      if (rawFieldErrors is Map) {
        rawFieldErrors.forEach((key, value) {
          if (key is String && value is String) {
            fieldErrors[key] = value;
          }
        });
      }

      final message = body['message'];

      if (message is String && message.trim().isNotEmpty) {
        return WorkerRepositoryException(
          message: message,
          statusCode: response?.statusCode,
          fieldErrors: fieldErrors,
        );
      }
    }

    return WorkerRepositoryException(
      message: response == null
          ? 'Unable to connect to the server. Check your connection and try again.'
          : 'The server could not complete this request. Please try again.',
      statusCode: response?.statusCode,
    );
  }

  @override
  String toString() => message;
}

class WorkerRepository {
  WorkerRepository(this._api);

  final WorkerApi _api;


  Future<WorkerPage> list(
      WorkerQuery query, {
        String? gender,
        String? labourOrigin,
        bool? availableForDefaultTeam,
        DateTime? availableForWorkDate,
      }) =>
      _run(
            () => _api.list(
          query,
          gender: gender,
          labourOrigin: labourOrigin,
          availableForDefaultTeam: availableForDefaultTeam,
          availableForWorkDate: availableForWorkDate,
        ),
      );


  Future<Worker> get(int id) => _run(() => _api.get(id));

  Future<Worker> create({
    required String employeeCode,
    required String workerName,
    String? mobileNumber,
    required String gender,
    required String labourOrigin,
  }) =>
      _run(
            () => _api.create(
          employeeCode: employeeCode,
          workerName: workerName,
          mobileNumber: mobileNumber,
          gender: gender,
          labourOrigin: labourOrigin,
        ),
      );

  Future<Worker> update({
    required int id,
    required String employeeCode,
    required String workerName,
    String? mobileNumber,
    required String gender,
    required String labourOrigin,
  }) =>
      _run(
            () => _api.update(
          id: id,
          employeeCode: employeeCode,
          workerName: workerName,
          mobileNumber: mobileNumber,
          gender: gender,
          labourOrigin: labourOrigin,
        ),
      );

  Future<Worker> updateStatus({
    required int id,
    required bool active,
  }) =>
      _run(() => _api.updateStatus(id: id, active: active));

  Future<T> _run<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on DioException catch (error) {
      throw WorkerRepositoryException.fromDio(error);
    }
  }
}
