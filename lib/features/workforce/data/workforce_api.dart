
import 'package:dio/dio.dart';

import '../models/bulk_workforce_assignment_request.dart';
import '../models/plant_workforce.dart';
import '../models/workforce_assignment.dart';
import '../models/workforce_assignment_page.dart';
import '../models/workforce_assignment_request.dart';
import '../models/workforce_lookup.dart';

class WorkforceApi {
  WorkforceApi(this._dio);

  final Dio _dio;

  Future<WorkforceLookup> getLookup({
    required String assignmentDate,
    required int plantId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/workforce-assignments/lookup',
      queryParameters: {
        'assignmentDate': assignmentDate,
        'plantId': plantId,
      },
    );

    return WorkforceLookup.fromJson(response.data!);
  }

  /// Loads active plants and all active supervisors for history filters.
  Future<WorkforceLookup> getAllLookup() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/workforce-assignments/lookup/all',
    );

    return WorkforceLookup.fromJson(response.data!);
  }

  /// Loads the assigned workforce for a plant and date.
  Future<PlantWorkforce> getPlantWorkforce({
    required int plantId,
    required String date,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/workforce-assignments/plant/$plantId',
      queryParameters: {'date': date},
    );

    return PlantWorkforce.fromJson(response.data!);
  }

  /// Creates an individual Supervisor or Worker assignment.
  Future<WorkforceAssignment> createAssignment({
    required WorkforceAssignmentRequest request,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/workforce-assignments',
      data: request.toJson(),
    );

    return WorkforceAssignment.fromJson(response.data!);
  }

  /// Creates one Supervisor group with multiple Workers.
  Future<List<WorkforceAssignment>> bulkAssign({
    required BulkWorkforceAssignmentRequest request,
  }) async {
    final response = await _dio.post<List<dynamic>>(
      '/workforce-assignments/bulk',
      data: request.toJson(),
    );

    return (response.data ?? [])
        .map(
          (item) => WorkforceAssignment.fromJson(
        item as Map<String, dynamic>,
      ),
    )
        .toList();
  }

  /// Retrieves paginated assignment history.
  Future<WorkforceAssignmentPage> list({
    int page = 0,
    int size = 20,
    String? assignmentDate,
    String? startDate,
    String? endDate,
    int? plantId,
    int? supervisorId,
    int? workerId,
    String? assignmentType,
    bool? active,
    String sortBy = 'assignmentDate',
    String direction = 'DESC',
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/workforce-assignments',
      queryParameters: {
        'page': page,
        'size': size,
        if (assignmentDate != null) 'assignmentDate': assignmentDate,
        if (startDate != null) 'startDate': startDate,
        if (endDate != null) 'endDate': endDate,
        if (plantId != null) 'plantId': plantId,
        if (supervisorId != null) 'supervisorId': supervisorId,
        if (workerId != null) 'workerId': workerId,
        if (assignmentType != null) 'assignmentType': assignmentType,
        if (active != null) 'active': active,
        'sortBy': sortBy,
        'direction': direction,
      },
    );

    return WorkforceAssignmentPage.fromJson(response.data!);
  }

  /// Retrieves one assignment by ID.
  Future<WorkforceAssignment> get(int id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/workforce-assignments/$id',
    );

    return WorkforceAssignment.fromJson(response.data!);
  }

  /// Soft-removes an assignment.
  Future<WorkforceAssignment> remove(int id) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/workforce-assignments/$id/remove',
    );

    return WorkforceAssignment.fromJson(response.data!);
  }
}
