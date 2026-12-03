import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../models/login_response.dart';
import '../../../core/network/dio_client.dart';

enum AuthStatus { initializing, unauthenticated, loading, authenticated }

class AuthState {
  final AuthStatus status;
  final String? username;
  final String? role;
  final List<String> roles;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.initializing,
    this.username,
    this.role,
    this.roles = const [],
    this.errorMessage,
  });

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading =>
      status == AuthStatus.loading || status == AuthStatus.initializing;

  bool hasRole(String role) =>
      roles.isEmpty ? this.role == role : roles.contains(role);

  bool hasAnyRole(Iterable<String> requiredRoles) => requiredRoles.any(hasRole);
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

class AuthController extends Notifier<AuthState> {
  int _operationId = 0;

  @override
  AuthState build() {
    void callback() => handleSessionExpired();
    void rolesCallback(List<String> roles) =>
        handleSessionRolesRefreshed(roles);
    final handlerId = DioClient.registerSessionExpiredHandler(
      callback,
      onRolesRefreshed: rolesCallback,
    );
    ref.onDispose(() {
      DioClient.unregisterSessionExpiredHandler(
        handlerId,
        callback,
        onRolesRefreshed: rolesCallback,
      );
    });

    return const AuthState();
  }

  Future<void> restoreSession() async {
    final operationId = ++_operationId;
    try {
      final session = await ref.read(authRepositoryProvider).restoreSession();

      if (operationId != _operationId) return;
      if (session == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);
        return;
      }

      state = AuthState(
        status: AuthStatus.authenticated,
        username: session.username,
        role: session.role,
        roles: session.roles,
      );
    } catch (_) {
      if (operationId != _operationId) return;
      // A transient restore failure must not erase potentially valid tokens.

      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  void handleSessionExpired() {
    _operationId++;
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: 'Your session has expired. Please log in again.',
    );
  }

  void handleSessionRolesRefreshed(List<String> roles) {
    if (!state.isAuthenticated || roles.isEmpty) return;
    final updatedRoles = List<String>.unmodifiable(roles.toSet());
    state = AuthState(
      status: AuthStatus.authenticated,
      username: state.username,
      role: updatedRoles.contains('SUPER_ADMIN')
          ? 'SUPER_ADMIN'
          : updatedRoles.first,
      roles: updatedRoles,
    );
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final operationId = ++_operationId;
    state = const AuthState(status: AuthStatus.loading);

    try {
      final LoginResponse response = await ref
          .read(authRepositoryProvider)
          .login(username: username, password: password);

      if (operationId != _operationId) return;

      state = AuthState(
        status: AuthStatus.authenticated,
        username: response.username,
        role: response.effectiveRole,
        roles: response.roles,
      );
    } on DioException catch (e) {
      if (operationId != _operationId) return;
      String message = 'Unable to connect to the server.';

      if (e.response?.statusCode == 401) {
        message = 'Invalid username or password.';
      } else if (e.response?.statusCode == 403) {
        message = 'You are not authorized to log in.';
      } else if (e.response?.data is Map) {
        final data = e.response!.data as Map;
        final serverMessage = data['message'];

        if (serverMessage is String && serverMessage.trim().isNotEmpty) {
          message = serverMessage;
        }
      }

      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: message,
      );
    } catch (_) {
      if (operationId != _operationId) return;
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Something went wrong. Please try again.',
      );
    }
  }

  Future<void> logout() async {
    final operationId = ++_operationId;
    state = const AuthState(status: AuthStatus.unauthenticated);
    await ref.read(authRepositoryProvider).logout();

    if (operationId != _operationId) return;
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
