
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../models/login_response.dart';
import '../../../core/network/dio_client.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  loading,
  authenticated,
}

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
      status == AuthStatus.loading ||
          status == AuthStatus.initializing;
}

final authRepositoryProvider =
Provider<AuthRepository>((ref) => AuthRepository());

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    DioClient.onSessionExpired = handleSessionExpired;

    return const AuthState();
  }

  Future<void> restoreSession() async {
    try {
      final session =
      await ref.read(authRepositoryProvider).restoreSession();

      if (session == null) {
        state = const AuthState(
          status: AuthStatus.unauthenticated,
        );
        return;
      }

      state = AuthState(
        status: AuthStatus.authenticated,
        username: session.username,
        role: session.role,
        roles: [session.role],
      );
    } catch (_) {
      await ref.read(authRepositoryProvider).logout();

      state = const AuthState(
        status: AuthStatus.unauthenticated,
      );
    }
  }

  void handleSessionExpired() {
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: 'Your session has expired. Please log in again.',
    );
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    state = const AuthState(status: AuthStatus.loading);

    try {
      final LoginResponse response =
      await ref.read(authRepositoryProvider).login(
        username: username,
        password: password,
      );

      state = AuthState(
        status: AuthStatus.authenticated,
        username: response.username,
        role: response.primaryRole,
        roles: response.roles,
      );
    } on DioException catch (e) {
      String message = 'Unable to connect to the server.';

      if (e.response?.statusCode == 401) {
        message = 'Invalid username or password.';
      } else if (e.response?.statusCode == 403) {
        message = 'You are not authorized to log in.';
      } else if (e.response?.data is Map) {
        final data = e.response!.data as Map;
        final serverMessage = data['message'];

        if (serverMessage is String &&
            serverMessage.trim().isNotEmpty) {
          message = serverMessage;
        }
      }

      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: message,
      );
    } catch (_) {
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Something went wrong. Please try again.',
      );
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();

    state = const AuthState(
      status: AuthStatus.unauthenticated,
    );
  }
}

final authProvider =
NotifierProvider<AuthController, AuthState>(AuthController.new);
