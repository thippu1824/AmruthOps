
class PlantDefaultTeam {
  const PlantDefaultTeam({
    required this.plantId,
    required this.plantCode,
    required this.plantName,
    this.supervisor,
    required this.workers,
  });

  final int plantId;
  final String plantCode;
  final String plantName;
  final DefaultTeamSupervisor? supervisor;
  final List<DefaultTeamWorker> workers;

  factory PlantDefaultTeam.fromJson(Map<String, dynamic> json) {
    final supervisorJson = json['supervisor'];
    final workersJson = json['workers'] as List<dynamic>? ?? [];

    return PlantDefaultTeam(
      plantId: (json['plantId'] as num).toInt(),
      plantCode: json['plantCode'] as String? ?? '',
      plantName: json['plantName'] as String? ?? '',
      supervisor: supervisorJson is Map<String, dynamic>
          ? DefaultTeamSupervisor.fromJson(supervisorJson)
          : null,
      workers: workersJson
          .whereType<Map<String, dynamic>>()
          .map(DefaultTeamWorker.fromJson)
          .toList(growable: false),
    );
  }
}

class DefaultTeamSupervisor {
  const DefaultTeamSupervisor({
    required this.id,
    required this.displayName,
    required this.username,
    required this.employeeCode,
  });

  final int id;
  final String displayName;
  final String username;
  final String employeeCode;

  factory DefaultTeamSupervisor.fromJson(Map<String, dynamic> json) {
    return DefaultTeamSupervisor(
      id: (json['id'] as num).toInt(),
      displayName: json['displayName'] as String? ?? '',
      username: json['username'] as String? ?? '',
      employeeCode: json['employeeCode'] as String? ?? '',
    );
  }
}

class DefaultTeamWorker {
  const DefaultTeamWorker({
    required this.id,
    required this.employeeCode,
    required this.workerName,
    this.mobileNumber,
    this.gender,
    this.labourOrigin,
  });

  final int id;
  final String employeeCode;
  final String workerName;
  final String? mobileNumber;
  final String? gender;
  final String? labourOrigin;

  factory DefaultTeamWorker.fromJson(Map<String, dynamic> json) {
    return DefaultTeamWorker(
      id: (json['id'] as num).toInt(),
      employeeCode: json['employeeCode'] as String? ?? '',
      workerName: json['workerName'] as String? ?? '',
      mobileNumber: json['mobileNumber'] as String?,
      gender: json['gender'] as String?,
      labourOrigin: json['labourOrigin'] as String?,
    );
  }
}
