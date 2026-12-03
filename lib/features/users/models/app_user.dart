class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.roles,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String username;
  final String displayName;
  final List<String> roles;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: (json['id'] as num).toInt(),
    username: json['username'] as String,
    displayName: json['displayName'] as String,
    roles: List<String>.unmodifiable(
      (json['roles'] as List<dynamic>).cast<String>().toSet(),
    ),
    active: json['active'] as bool,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}
