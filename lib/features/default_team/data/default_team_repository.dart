
import '../models/plant_default_team.dart';
import '../data/default_team_api.dart';

class DefaultTeamRepository {
  DefaultTeamRepository(this._api);

  final DefaultTeamApi _api;

  Future<PlantDefaultTeam> getDefaultTeam(int plantId) {
    return _api.getDefaultTeam(plantId);
  }

  Future<void> assignSupervisor({
    required int plantId,
    required int supervisorId,
  }) {
    return _api.assignSupervisor(
      plantId: plantId,
      supervisorId: supervisorId,
    );
  }

  Future<void> removeSupervisor(int plantId) {
    return _api.removeSupervisor(plantId);
  }

  Future<void> addWorkers({
    required int plantId,
    required List<int> workerIds,
  }) {
    return _api.addWorkers(
      plantId: plantId,
      workerIds: workerIds,
    );
  }

  Future<void> removeWorker({
    required int plantId,
    required int workerId,
  }) {
    return _api.removeWorker(
      plantId: plantId,
      workerId: workerId,
    );
  }
}
