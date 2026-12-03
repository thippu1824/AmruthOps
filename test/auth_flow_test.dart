import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:amruth_ops/features/auth/data/auth_api.dart';
import 'package:amruth_ops/features/auth/data/auth_repository.dart';
import 'package:amruth_ops/features/auth/models/login_response.dart';
import 'package:amruth_ops/features/auth/providers/auth_provider.dart';
import 'package:amruth_ops/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:amruth_ops/core/network/dio_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthRepository session restoration', () {
    test(
      'refreshes expired session and stores rotated credentials together',
      () async {
        final storage = MemoryTokenStorage()
          ..accessToken = 'old-access'
          ..refreshToken = 'old-refresh'
          ..username = 'operator'
          ..role = 'SUPERVISOR'
          ..expiresAt = 1;
        final api = FakeAuthApi()
          ..refreshResponse = response(
            accessToken: 'new-access',
            refreshToken: 'new-refresh',
          );

        final session = await AuthRepository(
          authApi: api,
          tokenStorage: storage,
        ).restoreSession();

        expect(session?.username, 'operator');
        expect(storage.savedSessions, hasLength(1));
        expect(storage.savedSessions.single.accessToken, 'new-access');
        expect(storage.savedSessions.single.refreshToken, 'new-refresh');
        expect(storage.savedSessions.single.tokenType, 'Bearer');
      },
    );

    test('preserves session on transient refresh failure', () async {
      final storage = MemoryTokenStorage()
        ..accessToken = 'old-access'
        ..refreshToken = 'still-valid-refresh'
        ..username = 'operator'
        ..role = 'SUPERVISOR'
        ..expiresAt = 1;
      final api = FakeAuthApi()
        ..refreshError = DioException(
          requestOptions: RequestOptions(path: '/auth/refresh'),
          type: DioExceptionType.connectionTimeout,
        );

      final session = await AuthRepository(
        authApi: api,
        tokenStorage: storage,
      ).restoreSession();

      expect(session?.username, 'operator');
      expect(storage.clearCount, 0);
      expect(storage.refreshToken, 'still-valid-refresh');
    });

    test('clears session on invalid refresh token', () async {
      final storage = MemoryTokenStorage()
        ..accessToken = 'old-access'
        ..refreshToken = 'invalid-refresh'
        ..username = 'operator'
        ..role = 'SUPERVISOR'
        ..expiresAt = 1;
      final api = FakeAuthApi()
        ..refreshError = DioException(
          requestOptions: RequestOptions(path: '/auth/refresh'),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/refresh'),
            statusCode: 401,
          ),
        );

      final session = await AuthRepository(
        authApi: api,
        tokenStorage: storage,
      ).restoreSession();

      expect(session, isNull);
      expect(storage.clearCount, 1);
    });

    test('clears session on malformed refresh response', () async {
      final storage = MemoryTokenStorage()
        ..accessToken = 'old-access'
        ..refreshToken = 'refresh'
        ..username = 'operator'
        ..role = 'SUPERVISOR'
        ..expiresAt = 1;
      final api = FakeAuthApi()
        ..refreshResponse = response(accessToken: '', refreshToken: '');

      final session = await AuthRepository(
        authApi: api,
        tokenStorage: storage,
      ).restoreSession();

      expect(session, isNull);
      expect(storage.clearCount, 1);
    });

    test(
      'refresh started before logout cannot persist rotated credentials',
      () async {
        final storage = MemoryTokenStorage()
          ..accessToken = 'old-access'
          ..refreshToken = 'old-refresh'
          ..username = 'operator'
          ..role = 'SUPERVISOR'
          ..expiresAt = 1;
        final api = FakeAuthApi();
        api.deferRefresh = true;
        final restoring = AuthRepository(
          authApi: api,
          tokenStorage: storage,
        ).restoreSession();
        await api.refreshStarted.future;

        await storage.clearSession();
        api.refreshCompleter.complete(
          response(accessToken: 'new-access', refreshToken: 'new-refresh'),
        );
        final session = await restoring;

        expect(session, isNull);
        expect(storage.accessToken, isNull);
        expect(storage.refreshToken, isNull);
        expect(storage.savedSessions, isEmpty);
      },
    );

    test(
      'restore reads cannot clear or replace a newer login session',
      () async {
        final storage = MemoryTokenStorage()
          ..accessToken = 'old-access'
          ..refreshToken = 'old-refresh'
          ..username = 'old-user'
          ..role = 'DISPATCHER'
          ..expiresAt = 1
          ..accessReadGate = Completer<void>()
          ..accessReadStarted = Completer<void>();
        final restoring = AuthRepository(
          authApi: FakeAuthApi(),
          tokenStorage: storage,
        ).restoreSession();
        await storage.accessReadStarted!.future;

        final generation = storage.beginNewSession();
        await storage.saveSession(
          accessToken: 'new-access',
          refreshToken: 'new-refresh',
          username: 'new-user',
          role: 'SUPERVISOR',
          expiresAtEpochSeconds: 9999999999,
          expectedGeneration: generation,
        );
        storage.accessReadGate!.complete();

        expect(await restoring, isNull);
        expect(storage.accessToken, 'new-access');
        expect(storage.refreshToken, 'new-refresh');
        expect(storage.username, 'new-user');
      },
    );

    test(
      'refresh write queued during logout deletion cannot restore tokens',
      () async {
        final backend = InMemoryTokenStorageDriver()
          ..values.addAll(_legacyValues());
        final storage = TokenStorage(storage: backend);
        final generation = storage.beginNewSession();
        backend.pauseDeletion();

        final logout = storage.clearSession();
        await backend.deleteStarted.future;
        final saving = storage.saveSession(
          accessToken: 'rotated-access',
          refreshToken: 'rotated-refresh',
          username: 'operator',
          role: 'SUPERVISOR',
          expectedGeneration: generation,
        );
        backend.allowDeletion.complete();

        await Future.wait([logout, saving]);
        expect(await storage.getAccessToken(), isNull);
        expect(await storage.getRefreshToken(), isNull);
        expect(backend.values, isEmpty);
      },
    );

    test(
      'restoration during logout deletion cannot read old credentials',
      () async {
        final backend = InMemoryTokenStorageDriver()
          ..values.addAll(_legacyValues());
        final storage = TokenStorage(storage: backend);
        storage.beginNewSession();
        backend.pauseDeletion();
        final logout = storage.clearSession();
        await backend.deleteStarted.future;
        final readsAtLogout = backend.readCount;

        final session = await AuthRepository(
          authApi: FakeAuthApi(),
          tokenStorage: storage,
        ).restoreSession();

        expect(session, isNull);
        expect(backend.readCount, readsAtLogout);
        backend.allowDeletion.complete();
        await logout;
        expect(backend.values, isEmpty);
      },
    );

    test(
      'active restore read returns no credentials after logout begins',
      () async {
        final backend = InMemoryTokenStorageDriver()
          ..values.addAll(_legacyValues());
        final storage = TokenStorage(storage: backend);
        storage.beginNewSession();
        backend.pauseRead();

        final accessToken = storage.getAccessToken();
        await backend.readStarted.future;
        final logout = storage.clearSession();
        backend.allowRead.complete();

        expect(await accessToken, isNull);
        await logout;
        expect(backend.readCount, 1);
        expect(backend.values, isEmpty);
      },
    );

    test('new login immediately after logout saves after deletion', () async {
      final backend = InMemoryTokenStorageDriver()
        ..values.addAll(_legacyValues());
      final storage = TokenStorage(storage: backend);
      storage.beginNewSession();
      backend.pauseDeletion();
      final logout = storage.clearSession();
      await backend.deleteStarted.future;
      final api = FakeAuthApi()
        ..loginResponse = response(
          accessToken: 'new-login-access',
          refreshToken: 'new-login-refresh',
          username: 'new-user',
        );

      final login = AuthRepository(
        authApi: api,
        tokenStorage: storage,
      ).login(username: 'new-user', password: 'secret');
      backend.allowDeletion.complete();
      await logout;
      await login;

      expect(await storage.getAccessToken(), 'new-login-access');
      expect(await storage.getRefreshToken(), 'new-login-refresh');
      expect(await storage.getUsername(), 'new-user');
      expect(backend.values.keys, contains('auth_session'));
      expect(backend.values.keys, isNot(contains('access_token')));
    });

    test(
      'older refresh cannot overwrite a login that starts afterward',
      () async {
        final backend = InMemoryTokenStorageDriver()
          ..values.addAll(_legacyValues());
        final storage = TokenStorage(storage: backend);
        storage.beginNewSession();
        final api = FakeAuthApi()..deferRefresh = true;
        final restoring = AuthRepository(
          authApi: api,
          tokenStorage: storage,
        ).restoreSession();
        await api.refreshStarted.future;

        api.loginResponse = response(
          accessToken: 'new-login-access',
          refreshToken: 'new-login-refresh',
          username: 'new-user',
        );
        await AuthRepository(
          authApi: api,
          tokenStorage: storage,
        ).login(username: 'new-user', password: 'secret');
        api.refreshCompleter.complete(
          response(
            accessToken: 'old-refresh-access',
            refreshToken: 'old-refresh-rotated',
          ),
        );
        await restoring;

        expect(await storage.getAccessToken(), 'new-login-access');
        expect(await storage.getRefreshToken(), 'new-login-refresh');
        expect(await storage.getUsername(), 'new-user');
      },
    );
  });

  group('AuthController operation ordering', () {
    test('pending restoration cannot overwrite a newer login', () async {
      final repository = DelayedAuthRepository();
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      container.read(authProvider);

      final restore = container.read(authProvider.notifier).restoreSession();
      await container
          .read(authProvider.notifier)
          .login(username: 'new-user', password: 'secret');
      repository.restoreCompleter.complete((
        username: 'old-user',
        role: 'DISPATCHER',
        roles: ['DISPATCHER'],
      ));
      await restore;

      expect(container.read(authProvider).username, 'new-user');
      expect(container.read(authProvider).isAuthenticated, isTrue);
    });

    test(
      'pending restoration cannot restore authentication after logout',
      () async {
        final repository = DelayedAuthRepository();
        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(repository)],
        );
        addTearDown(container.dispose);
        container.read(authProvider);

        final restore = container.read(authProvider.notifier).restoreSession();
        await container.read(authProvider.notifier).logout();
        repository.restoreCompleter.complete((
          username: 'old-user',
          role: 'DISPATCHER',
          roles: ['DISPATCHER'],
        ));
        await restore;

        expect(container.read(authProvider).status, AuthStatus.unauthenticated);
      },
    );
  });

  test(
    'concurrent 401 responses share refresh and retry with rotated token',
    () async {
      final storage = MemoryTokenStorage()
        ..accessToken = 'old-access'
        ..refreshToken = 'old-refresh'
        ..username = 'operator'
        ..role = 'SUPERVISOR';
      var refreshCount = 0;
      var protectedCount = 0;
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://unit.test/api'))
        ..httpClientAdapter = FunctionAdapter((request) async {
          refreshCount++;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return ResponseBody.fromString(
            jsonEncode({
              'accessToken': 'new-access',
              'refreshToken': 'new-refresh',
              'tokenType': 'Bearer',
              'expiresIn': 3600,
              'username': 'operator',
              'roles': ['SUPERVISOR'],
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });
      final dio = Dio(BaseOptions(baseUrl: 'https://unit.test/api'));
      dio.httpClientAdapter = FunctionAdapter((request) async {
        protectedCount++;
        if (request.headers['Authorization'] == 'Bearer new-access') {
          return ResponseBody.fromString('{"ok":true}', 200);
        }
        return ResponseBody.fromString('unauthorized', 401);
      });
      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: storage,
          refreshDio: refreshDio,
          retryDio: dio,
        ),
      );

      final responses = await Future.wait([
        dio.get<dynamic>('/protected'),
        dio.get<dynamic>('/protected'),
      ]);

      expect(responses, hasLength(2));
      expect(refreshCount, 1);
      expect(protectedCount, 4);
      expect(storage.refreshToken, 'new-refresh');
    },
  );
}

LoginResponse response({
  String accessToken = 'access',
  String refreshToken = 'refresh',
  String username = 'operator',
}) => LoginResponse(
  accessToken: accessToken,
  refreshToken: refreshToken,
  tokenType: 'Bearer',
  expiresIn: 3600,
  username: username,
  roles: const ['SUPERVISOR'],
);

Map<String, String> _legacyValues() => {
  'access_token': 'old-access',
  'refresh_token': 'old-refresh',
  'username': 'operator',
  'user_role': 'SUPERVISOR',
};

class FakeAuthApi extends AuthApi {
  FakeAuthApi() : super(dio: Dio());

  LoginResponse? refreshResponse;
  LoginResponse loginResponse = response();
  Object? refreshError;
  bool deferRefresh = false;
  final Completer<void> refreshStarted = Completer<void>();
  final Completer<LoginResponse> refreshCompleter = Completer<LoginResponse>();

  @override
  Future<LoginResponse> refresh({required String refreshToken}) async {
    if (!refreshStarted.isCompleted) refreshStarted.complete();
    if (deferRefresh) return refreshCompleter.future;
    if (refreshError != null) throw refreshError!;
    return refreshResponse!;
  }

  @override
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async => loginResponse;
}

class InMemoryTokenStorageDriver implements TokenStorageDriver {
  final Map<String, String> values = {};
  int readCount = 0;
  bool _pauseDeletion = false;
  bool _pauseRead = false;
  final Completer<void> deleteStarted = Completer<void>();
  final Completer<void> allowDeletion = Completer<void>();
  final Completer<void> readStarted = Completer<void>();
  final Completer<void> allowRead = Completer<void>();

  void pauseDeletion() => _pauseDeletion = true;
  void pauseRead() => _pauseRead = true;

  @override
  Future<String?> read({required String key}) async {
    readCount++;
    final value = values[key];
    if (_pauseRead && key == 'auth_session' && !readStarted.isCompleted) {
      readStarted.complete();
      await allowRead.future;
    }
    return value;
  }

  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }

  @override
  Future<void> delete({required String key}) async {
    if (_pauseDeletion && !deleteStarted.isCompleted) {
      deleteStarted.complete();
      await allowDeletion.future;
    }
    values.remove(key);
  }
}

class MemoryTokenStorage extends TokenStorage {
  String? accessToken;
  String? refreshToken;
  String? username;
  String? role;
  List<String>? roles;
  int? expiresAt;
  int clearCount = 0;
  int _generation = 0;
  bool _invalidated = false;
  Completer<void>? accessReadGate;
  Completer<void>? accessReadStarted;
  final List<
    ({
      String accessToken,
      String refreshToken,
      String tokenType,
      String username,
      String role,
    })
  >
  savedSessions = [];

  @override
  int get generation => _generation;
  @override
  bool get isInvalidated => _invalidated;

  @override
  int beginNewSession() {
    _invalidated = false;
    return ++_generation;
  }

  @override
  Future<String?> getAccessToken() async {
    final token = accessToken;
    accessReadStarted?.complete();
    await accessReadGate?.future;
    return token;
  }

  @override
  Future<String?> getRefreshToken() async => refreshToken;
  @override
  Future<String?> getUsername() async => username;
  @override
  Future<String?> getRole() async => role;
  @override
  Future<List<String>> getRoles() async =>
      roles ?? (role == null ? const [] : [role!]);
  @override
  Future<String?> getTokenType() async => 'Bearer';
  @override
  Future<int?> getExpiresAt() async => expiresAt;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String tokenType = 'Bearer',
    required String username,
    required String role,
    List<String>? roles,
    int? expiresAtEpochSeconds,
    int? expectedGeneration,
  }) async {
    if (expectedGeneration != null && expectedGeneration != _generation) return;
    if (_invalidated) return;
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.username = username;
    this.role = role;
    this.roles = roles ?? [role];
    expiresAt = expiresAtEpochSeconds;
    savedSessions.add((
      accessToken: accessToken,
      refreshToken: refreshToken,
      tokenType: tokenType,
      username: username,
      role: role,
    ));
  }

  @override
  Future<void> clearSession({int? expectedGeneration}) async {
    if (expectedGeneration != null && expectedGeneration != _generation) {
      return;
    }
    _generation++;
    _invalidated = true;
    clearCount++;
    accessToken = null;
    refreshToken = null;
    username = null;
    role = null;
    roles = null;
    expiresAt = null;
  }
}

class FunctionAdapter implements HttpClientAdapter {
  FunctionAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions request) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);

  @override
  void close({bool force = false}) {}
}

class DelayedAuthRepository extends AuthRepository {
  final Completer<({String username, String role, List<String> roles})?>
  restoreCompleter =
      Completer<({String username, String role, List<String> roles})?>();

  @override
  Future<({String username, String role, List<String> roles})?>
  restoreSession() => restoreCompleter.future;

  @override
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async => response(username: username);

  @override
  Future<void> logout() async {}
}
