import 'package:dio/dio.dart';

import '../models/plant.dart';
import '../models/plant_page.dart';
import 'plant_api.dart';

class PlantRepositoryException implements Exception {
  const PlantRepositoryException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  factory PlantRepositoryException.fromDio(DioException error) {
    final response = error.response;
    final data = response?.data;
    if (data is Map) {
      final body = Map<String, dynamic>.from(data);
      final rawFieldErrors = body['fieldErrors'];
      final fieldErrors = <String, String>{};
      if (rawFieldErrors is Map) {
        rawFieldErrors.forEach((key, value) {
          if (key is String && value is String) fieldErrors[key] = value;
        });
      }
      final message = body['message'];
      if (message is String && message.trim().isNotEmpty) {
        return PlantRepositoryException(
          message: message,
          statusCode: response?.statusCode,
          fieldErrors: fieldErrors,
        );
      }
    }

    return PlantRepositoryException(
      message: response == null
          ? 'Unable to connect to the server. Check your connection and try again.'
          : 'The server could not complete this request. Please try again.',
      statusCode: response?.statusCode,
    );
  }

  @override
  String toString() => message;
}

class PlantRepository {
  PlantRepository(this._api);

  final PlantApi _api;

  Future<PlantPage> list(PlantQuery query) => _run(() => _api.list(query));

  Future<Plant> get(int id) => _run(() => _api.get(id));

  Future<Plant> create({
    required String plantCode,
    required String plantName,
    String? description,
  }) => _run(
    () => _api.create(
      plantCode: plantCode,
      plantName: plantName,
      description: description,
    ),
  );

  Future<Plant> update({
    required int id,
    required String plantCode,
    required String plantName,
    String? description,
  }) => _run(
    () => _api.update(
      id: id,
      plantCode: plantCode,
      plantName: plantName,
      description: description,
    ),
  );

  Future<Plant> updateStatus({required int id, required bool active}) =>
      _run(() => _api.updateStatus(id: id, active: active));

  Future<T> _run<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on DioException catch (error) {
      throw PlantRepositoryException.fromDio(error);
    }
  }
}
