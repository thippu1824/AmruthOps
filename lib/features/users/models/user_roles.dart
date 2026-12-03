import 'dart:convert';

const supportedUserRoles = [
  'SUPER_ADMIN',
  'DISPATCHER',
  'PLANT_COORDINATOR',
  'SUPERVISOR',
];

String userRoleLabel(String role) => switch (role) {
  'SUPER_ADMIN' => 'Super Admin',
  'DISPATCHER' => 'Dispatcher',
  'PLANT_COORDINATOR' => 'Plant Coordinator',
  'SUPERVISOR' => 'Supervisor',
  _ => role,
};

String? userPasswordError(String password) {
  if (password.length < 12) return 'Password must be at least 12 characters.';
  if (password.length > 72 || password.codeUnits.length > 72) {
    return 'Password must be no more than 72 characters.';
  }
  if (utf8.encode(password).length > 72) {
    return 'Password must be no more than 72 UTF-8 bytes.';
  }
  return null;
}
