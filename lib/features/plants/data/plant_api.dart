import 'package:dio/dio.dart';

import '../models/plant.dart';
import '../models/plant_page.dart';

class PlantApi {
  PlantApi(this._dio);

  final Dio _dio;

  Future<PlantPage> list(PlantQuery query) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/plants',
      queryParameters: {
        'page': query.page,
        'size': query.size,
        if (query.search.trim().isNotEmpty) 'search': query.search.trim(),
        if (query.active != null) 'active': query.active,
        'sortBy': query.sortBy,
        'direction': query.direction,
      },
    );
    return PlantPage.fromJson(response.data!);
  }

  Future<Plant> get(int id) async {
    final response = await _dio.get<Map<String, dynamic>>('/plants/$id');
    return Plant.fromJson(response.data!);
  }

  Future<Plant> create({
    required String plantCode,
    required String plantName,
    String? description,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/plants',
      data: _writeBody(plantCode, plantName, description),
    );
    return Plant.fromJson(response.data!);
  }

  Future<Plant> update({
    required int id,
    required String plantCode,
    required String plantName,
    String? description,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/plants/$id',
      data: _writeBody(plantCode, plantName, description),
    );
    return Plant.fromJson(response.data!);
  }

  Future<Plant> updateStatus({required int id, required bool active}) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/plants/$id/status',
      data: {'active': active},
    );
    return Plant.fromJson(response.data!);
  }

  Map<String, dynamic> _writeBody(
    String plantCode,
    String plantName,
    String? description,
  ) => {
    'plantCode': plantCode.trim(),
    'plantName': plantName.trim(),
    'description': description?.trim().isEmpty == true
        ? null
        : description?.trim(),
  };
}
