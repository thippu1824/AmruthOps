
class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.employeeCode,
    required this.phoneNumber,
    required this.gender,
    required this.email,
    required this.roles,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String username;
  final String displayName;

  final String? employeeCode;
  final String? phoneNumber;
  final String? gender;
  final String? email;

  final List<String> roles;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: (json['id'] as num).toInt(),
    username: json['username'] as String,
    displayName: json['displayName'] as String,
    employeeCode: json['employeeCode'] as String?,
    phoneNumber: json['phoneNumber'] as String?,
    gender: json['gender'] as String?,
    email: json['email'] as String?,
    roles: List<String>.unmodifiable(
      (json['roles'] as List<dynamic>).cast<String>().toSet(),
    ),
    active: json['active'] as bool,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}
