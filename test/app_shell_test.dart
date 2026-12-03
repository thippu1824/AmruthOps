import 'package:amruth_ops/core/router/app_router.dart';
import 'package:amruth_ops/features/auth/data/auth_repository.dart';
import 'package:amruth_ops/features/auth/models/login_response.dart';
import 'package:amruth_ops/features/auth/presentation/login_screen.dart';
import 'package:amruth_ops/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  const roles = <({String role, String path, String title})>[
    (role: 'SUPER_ADMIN', path: '/super-admin', title: 'Super Admin Dashboard'),
    (role: 'DISPATCHER', path: '/dispatcher', title: 'Dispatcher Workspace'),
    (
      role: 'PLANT_COORDINATOR',
      path: '/plant-coordinator',
      title: 'Plant Coordinator Workspace',
    ),
    (role: 'SUPERVISOR', path: '/supervisor', title: 'Supervisor Workspace'),
  ];

  for (final entry in roles) {
    testWidgets('${entry.role} sees its authenticated workspace', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final harness = await _mountApp(tester, role: entry.role);

      expect(
        harness.router.routeInformationProvider.value.uri.path,
        entry.path,
      );
      expect(find.text(entry.title), findsOneWidget);
      expect(find.text('AmruthOps'), findsOneWidget);
      expect(find.byTooltip('Sign out'), findsOneWidget);
    });
  }

  testWidgets('tablet shell renders role navigation rail', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _mountApp(tester, role: 'DISPATCHER');

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Dispatcher Home'), findsOneWidget);
  });

  testWidgets('authenticated users are redirected from another role route', (
    tester,
  ) async {
    final harness = await _mountApp(tester, role: 'SUPERVISOR');

    harness.router.go('/super-admin');
    await tester.pumpAndSettle();

    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/supervisor',
    );
    expect(find.text('Supervisor Workspace'), findsOneWidget);
  });

  testWidgets('unauthenticated users cannot open a protected route', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final harness = await _mountApp(tester, initiallyAuthenticated: false);

    harness.router.go('/super-admin');
    await tester.pumpAndSettle();

    expect(harness.router.routeInformationProvider.value.uri.path, '/login');
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('logout uses AuthController and returns to login', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final harness = await _mountApp(tester, role: 'PLANT_COORDINATOR');

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();

    expect(harness.repository.logoutCount, 1);
    expect(harness.router.routeInformationProvider.value.uri.path, '/login');
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}

Future<_Harness> _mountApp(
  WidgetTester tester, {
  String role = 'SUPERVISOR',
  bool initiallyAuthenticated = true,
}) async {
  final repository = _ShellAuthRepository(
    role: initiallyAuthenticated ? role : null,
  );
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  final router = container.read(routerProvider);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(0.85)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return _Harness(router: router, repository: repository);
}

class _Harness {
  const _Harness({required this.router, required this.repository});

  final GoRouter router;
  final _ShellAuthRepository repository;
}

class _ShellAuthRepository extends AuthRepository {
  _ShellAuthRepository({required this.role});

  final String? role;
  int logoutCount = 0;

  @override
  Future<({String username, String role, List<String> roles})?>
  restoreSession() async => role == null
      ? null
      : (username: 'Test Operator', role: role!, roles: [role!]);

  @override
  Future<void> logout() async {
    logoutCount++;
  }

  @override
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async => throw UnimplementedError();
}
