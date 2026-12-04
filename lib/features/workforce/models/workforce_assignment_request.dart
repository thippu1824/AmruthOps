
class WorkforceAssignmentRequest {
  const WorkforceAssignmentRequest({
    required this.assignmentDate,
    required this.plantId,
    required this.assignmentType,
    this.supervisorId,
    this.workerId,
  });

  final String assignmentDate;
  final int plantId;
  final String assignmentType;
  final int? supervisorId;
  final int? workerId;

  Map<String, dynamic> toJson() {
    return {
      'assignmentDate': assignmentDate,
      'plantId': plantId,
      'assignmentType': assignmentType,
      'supervisorId': supervisorId,
      'workerId': workerId,
    };
  }
}
