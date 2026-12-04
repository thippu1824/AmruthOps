class WorkforceLookup {
  const WorkforceLookup({
    required this.plants,
    required this.supervisors,
  });

  final List<WorkforcePlantOption> plants;
  final List<WorkforceSupervisorOption> supervisors;

  factory WorkforceLookup.fromJson(Map<String, dynamic> json) {
    return WorkforceLookup(
      plants: (json['plants'] as List<dynamic>? ?? [])
          .map(
            (item) => WorkforcePlantOption.fromJson(
          item as Map<String, dynamic>,
        ),
      )
          .toList(),
      supervisors: (json['supervisors'] as List<dynamic>? ?? [])
          .map(
            (item) => WorkforceSupervisorOption.fromJson(
          item as Map<String, dynamic>,
        ),
      )
          .toList(),
    );
  }
}

class WorkforcePlantOption {
  const WorkforcePlantOption({
    required this.id,
    required this.plantCode,
    required this.plantName,
    required this.active,
  });

  final int id;
  final String plantCode;
  final String plantName;
  final bool active;

  factory WorkforcePlantOption.fromJson(Map<String, dynamic> json) {
    return WorkforcePlantOption(
      id: (json['id'] as num).toInt(),
      plantCode: json['plantCode'] as String,
      plantName: json['plantName'] as String,
      active: json['active'] as bool? ?? true,
    );
  }
}

class WorkforceSupervisorOption {
  const WorkforceSupervisorOption({
    required this.id,
    required this.username,
    required this.displayName,
  });

  final int id;
  final String username;
  final String displayName;

  factory WorkforceSupervisorOption.fromJson(
      Map<String, dynamic> json,
      ) {
    return WorkforceSupervisorOption(
      id: (json['id'] as num).toInt(),
      username: json['username'] as String,
      displayName: json['displayName'] as String,
    );
  }
}
