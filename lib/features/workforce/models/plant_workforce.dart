
class PlantWorkforce {
  const PlantWorkforce({
    required this.plantId,
    required this.plantName,
    required this.assignmentDate,
    required this.supervisorGroups,
  });

  final int plantId;
  final String plantName;
  final DateTime assignmentDate;
  final List<SupervisorGroup> supervisorGroups;

  factory PlantWorkforce.fromJson(Map<String, dynamic> json) {
    return PlantWorkforce(
      plantId: (json['plantId'] as num).toInt(),
      plantName: json['plantName'] as String,
      assignmentDate: DateTime.parse(
        json['assignmentDate'] as String,
      ),
      supervisorGroups: (json['supervisorGroups'] as List<dynamic>? ?? [])
          .map(
            (item) => SupervisorGroup.fromJson(
          item as Map<String, dynamic>,
        ),
      )
          .toList(),
    );
  }
}

class SupervisorGroup {
  const SupervisorGroup({
    required this.supervisorId,
    required this.supervisorName,
    required this.workers,
  });

  final int supervisorId;
  final String supervisorName;
  final List<AssignedWorkerSummary> workers;

  factory SupervisorGroup.fromJson(Map<String, dynamic> json) {
    return SupervisorGroup(
      supervisorId: (json['supervisorId'] as num).toInt(),
      supervisorName: json['supervisorName'] as String,
      workers: (json['workers'] as List<dynamic>? ?? [])
          .map(
            (item) => AssignedWorkerSummary.fromJson(
          item as Map<String, dynamic>,
        ),
      )
          .toList(),
    );
  }
}

class AssignedWorkerSummary {
  const AssignedWorkerSummary({
    required this.workerId,
    required this.workerName,
    this.gender,
    this.labourOrigin,
  });

  final int workerId;
  final String workerName;
  final String? gender;
  final String? labourOrigin;

  factory AssignedWorkerSummary.fromJson(
      Map<String, dynamic> json,
      ) {
    return AssignedWorkerSummary(
      workerId: (json['workerId'] as num).toInt(),
      workerName: json['workerName'] as String,
      gender: json['gender'] as String?,
      labourOrigin: json['labourOrigin'] as String?,
    );
  }
}
