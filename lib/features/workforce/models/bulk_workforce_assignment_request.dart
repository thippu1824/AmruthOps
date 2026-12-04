
class BulkWorkforceAssignmentRequest {
  const BulkWorkforceAssignmentRequest({
    required this.assignmentDate,
    required this.plantId,
    required this.supervisorGroups,
  });

  final String assignmentDate;
  final int plantId;
  final List<BulkSupervisorGroup> supervisorGroups;

  Map<String, dynamic> toJson() {
    return {
      'assignmentDate': assignmentDate,
      'plantId': plantId,
      'supervisorGroups': supervisorGroups
          .map((group) => group.toJson())
          .toList(),
    };
  }
}

class BulkSupervisorGroup {
  const BulkSupervisorGroup({
    required this.supervisorId,
    required this.workerIds,
  });

  final int supervisorId;
  final List<int> workerIds;

  Map<String, dynamic> toJson() {
    return {
      'supervisorId': supervisorId,
      'workerIds': workerIds,
    };
  }
}
