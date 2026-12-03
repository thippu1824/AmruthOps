class LoginResponse {
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresIn;
  final String username;
  final List<String> roles;

  const LoginResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresIn,
    required this.username,
    required this.roles,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      tokenType: json['tokenType'] as String,
      expiresIn: (json['expiresIn'] as num).toInt(),
      username: json['username'] as String,
      roles: List<String>.from(json['roles'] as List),
    );
  }

  String get primaryRole => roles.first;

  /// Prefer Super Admin when a user has multiple roles. The remaining roles
  /// continue to grant access to their own destinations.
  String get effectiveRole =>
      roles.contains('SUPER_ADMIN') ? 'SUPER_ADMIN' : primaryRole;
}
