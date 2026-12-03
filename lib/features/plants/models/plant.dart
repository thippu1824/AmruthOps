class Plant {
  const Plant({
    required this.id,
    required this.plantCode,
    required this.plantName,
    required this.description,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String plantCode;
  final String plantName;
  final String? description;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Plant.fromJson(Map<String, dynamic> json) => Plant(
    id: (json['id'] as num).toInt(),
    plantCode: json['plantCode'] as String,
    plantName: json['plantName'] as String,
    description: json['description'] as String?,
    active: json['active'] as bool,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}
