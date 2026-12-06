
import 'package:dio/dio.dart';

import '../models/plant_default_team.dart';

class DefaultTeamApi {
  DefaultTeamApi(this._dio);

  final Dio _dio;

  /// Fetches the default team configured for a plant.
  Future<PlantDefaultTeam> getDefaultTeam(int plantId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/plants/$plantId/default-team',
    );

    return PlantDefaultTeam.fromJson(response.data!);
  }

  /// Assigns or replaces the default supervisor.
  Future<void> assignSupervisor({
    required int plantId,
    required int supervisorId,
  }) async {
    await _dio.put<void>(
      '/plants/$plantId/default-team/supervisor',
      data: {
        'supervisorId': supervisorId,
      },
    );
  }

  /// Removes the default supervisor.
  Future<void> removeSupervisor(int plantId) async {
    await _dio.delete<void>(
      '/plants/$plantId/default-team/supervisor',
    );
  }

  /// Adds multiple workers to the plant's default team.
  Future<void> addWorkers({
    required int plantId,
    required List<int> workerIds,
  }) async {
    if (workerIds.isEmpty) {
      throw ArgumentError('At least one worker must be selected.');
    }

    await _dio.post<void>(
      '/plants/$plantId/default-team/workers',
      data: {
        'workerIds': workerIds.toSet().toList(growable: false),
      },
    );
  }

  /// Removes a worker from the plant's default team.
  Future<void> removeWorker({
    required int plantId,
    required int workerId,
  }) async {
    await _dio.delete<void>(
      '/plants/$plantId/default-team/workers/$workerId',
    );
  }
}
