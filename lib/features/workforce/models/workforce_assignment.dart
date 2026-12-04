
class WorkforceAssignment {
  const WorkforceAssignment({
    required this.assignmentId,
    required this.assignmentDate,
    required this.plantId,
    required this.plantName,
    required this.assignmentType,
    this.supervisorId,
    this.supervisorName,
    this.workerId,
    this.workerName,
    required this.assignmentActive,
    required this.assignedBy,
    this.createdAt,
    this.updatedAt,
    this.removedAt,
  });

  final int assignmentId;
  final DateTime assignmentDate;
  final int plantId;
  final String plantName;
  final String assignmentType;

  final int? supervisorId;
  final String? supervisorName;

  final int? workerId;
  final String? workerName;

  final bool assignmentActive;
  final String assignedBy;

  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? removedAt;

  bool get isSupervisor => assignmentType == 'SUPERVISOR';

  bool get isWorker => assignmentType == 'WORKER';

  factory WorkforceAssignment.fromJson(
      Map<String, dynamic> json,
      ) {
    return WorkforceAssignment(
      assignmentId: (json['assignmentId'] as num).toInt(),
      assignmentDate: DateTime.parse(
        json['assignmentDate'] as String,
      ),
      plantId: (json['plantId'] as num).toInt(),
      plantName: json['plantName'] as String,
      assignmentType: json['assignmentType'] as String,
      supervisorId: (json['supervisorId'] as num?)?.toInt(),
      supervisorName: json['supervisorName'] as String?,
      workerId: (json['workerId'] as num?)?.toInt(),
      workerName: json['workerName'] as String?,
      assignmentActive: json['assignmentActive'] as bool,
      assignedBy: json['assignedBy'] as String,
      createdAt: _parseDateTime(json['createdAt']),
      updatedAt: _parseDateTime(json['updatedAt']),
      removedAt: _parseDateTime(json['removedAt']),
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.parse(value as String);
  }
}
