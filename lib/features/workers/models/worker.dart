
class Worker {
  const Worker({
    required this.id,
    required this.employeeCode,
    required this.workerName,
    required this.mobileNumber,
    required this.gender,
    required this.labourOrigin,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String employeeCode;
  final String workerName;
  final String? mobileNumber;
  final String? gender;
  final String? labourOrigin;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Worker.fromJson(Map<String, dynamic> json) {
    return Worker(
      id: (json['id'] as num).toInt(),
      employeeCode: json['employeeCode'] as String,
      workerName: json['workerName'] as String,
      mobileNumber: json['mobileNumber'] as String?,
      gender: json['gender'] as String?,
      labourOrigin: json['labourOrigin'] as String?,
      active: json['active'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
