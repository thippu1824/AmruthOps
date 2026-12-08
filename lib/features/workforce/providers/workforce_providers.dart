
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../data/workforce_api.dart';
import '../data/workforce_repository.dart';
import '../models/plant_workforce.dart';
import '../models/workforce_assignment.dart';
import '../models/workforce_assignment_page.dart';
import '../models/workforce_lookup.dart';

final workforceApiProvider = Provider<WorkforceApi>(
      (ref) => WorkforceApi(DioClient.instance),
);

final workforceRepositoryProvider = Provider<WorkforceRepository>(
      (ref) => WorkforceRepository(ref.watch(workforceApiProvider)),
);

final workforceLookupProvider = FutureProvider.family<
    WorkforceLookup,
    ({String assignmentDate, int plantId})>(
      (ref, query) {
    return ref.watch(workforceRepositoryProvider).getLookup(
      assignmentDate: query.assignmentDate,
      plantId: query.plantId,
    );
  },
);

final workforceAllLookupProvider =
FutureProvider<WorkforceLookup>((ref) {
  return ref.watch(workforceRepositoryProvider).getAllLookup();
});

final plantWorkforceProvider =
FutureProvider.family<PlantWorkforce, PlantWorkforceQuery>(
      (ref, query) {
    return ref.watch(workforceRepositoryProvider).getPlantWorkforce(
      plantId: query.plantId,
      date: query.date,
    );
  },
);

final workforceAssignmentPageProvider =
FutureProvider.family<WorkforceAssignmentPage, WorkforceHistoryQuery>(
      (ref, query) {
    return ref.watch(workforceRepositoryProvider).list(
      page: query.page,
      size: query.size,
      assignmentDate: query.assignmentDate,
      startDate: query.startDate,
      endDate: query.endDate,
      plantId: query.plantId,
      supervisorId: query.supervisorId,
      workerId: query.workerId,
      assignmentType: query.assignmentType,
      active: query.active,
      sortBy: query.sortBy,
      direction: query.direction,
    );
  },
);

final workforceAssignmentDetailsProvider =
FutureProvider.family<WorkforceAssignment, int>(
      (ref, id) => ref.watch(workforceRepositoryProvider).get(id),
);

class PlantWorkforceQuery {
  const PlantWorkforceQuery({
    required this.plantId,
    required this.date,
  });

  final int plantId;
  final String date;

  @override
  bool operator ==(Object other) {
    return other is PlantWorkforceQuery &&
        other.plantId == plantId &&
        other.date == date;
  }

  @override
  int get hashCode => Object.hash(plantId, date);
}

class WorkforceHistoryQuery {
  const WorkforceHistoryQuery({
    this.page = 0,
    this.size = 20,
    this.assignmentDate,
    this.startDate,
    this.endDate,
    this.plantId,
    this.supervisorId,
    this.workerId,
    this.assignmentType,
    this.active,
    this.sortBy = 'assignmentDate',
    this.direction = 'DESC',
  });

  final int page;
  final int size;
  final String? assignmentDate;
  final String? startDate;
  final String? endDate;
  final int? plantId;
  final int? supervisorId;
  final int? workerId;
  final String? assignmentType;
  final bool? active;
  final String sortBy;
  final String direction;

  @override
  bool operator ==(Object other) {
    return other is WorkforceHistoryQuery &&
        other.page == page &&
        other.size == size &&
        other.assignmentDate == assignmentDate &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.plantId == plantId &&
        other.supervisorId == supervisorId &&
        other.workerId == workerId &&
        other.assignmentType == assignmentType &&
        other.active == active &&
        other.sortBy == sortBy &&
        other.direction == direction;
  }

  @override
  int get hashCode => Object.hash(
    page,
    size,
    assignmentDate,
    startDate,
    endDate,
    plantId,
    supervisorId,
    workerId,
    assignmentType,
    active,
    sortBy,
    direction,
  );
}
