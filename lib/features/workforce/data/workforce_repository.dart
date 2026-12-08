
import '../models/bulk_workforce_assignment_request.dart';
import '../models/plant_workforce.dart';
import '../models/workforce_assignment.dart';
import '../models/workforce_assignment_page.dart';
import '../models/workforce_assignment_request.dart';
import '../models/workforce_lookup.dart';
import 'workforce_api.dart';

class WorkforceRepository {
  WorkforceRepository(this._api);

  final WorkforceApi _api;

  Future<WorkforceLookup> getLookup({
    required String assignmentDate,
    required int plantId,
  }) {
    return _api.getLookup(
      assignmentDate: assignmentDate,
      plantId: plantId,
    );
  }

  /// Loads active plants and all active supervisors for history filters.
  Future<WorkforceLookup> getAllLookup() {
    return _api.getAllLookup();
  }

  Future<PlantWorkforce> getPlantWorkforce({
    required int plantId,
    required String date,
  }) {
    return _api.getPlantWorkforce(
      plantId: plantId,
      date: date,
    );
  }

  Future<WorkforceAssignment> createAssignment({
    required WorkforceAssignmentRequest request,
  }) {
    return _api.createAssignment(request: request);
  }

  Future<List<WorkforceAssignment>> bulkAssign({
    required BulkWorkforceAssignmentRequest request,
  }) {
    return _api.bulkAssign(request: request);
  }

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
  }) {
    return _api.list(
      page: page,
      size: size,
      assignmentDate: assignmentDate,
      startDate: startDate,
      endDate: endDate,
      plantId: plantId,
      supervisorId: supervisorId,
      workerId: workerId,
      assignmentType: assignmentType,
      active: active,
      sortBy: sortBy,
      direction: direction,
    );
  }

  Future<WorkforceAssignment> get(int id) {
    return _api.get(id);
  }

  Future<WorkforceAssignment> remove(int id) {
    return _api.remove(id);
  }
}
