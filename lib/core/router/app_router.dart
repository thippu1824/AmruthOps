
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/dashboard/presentation/authenticated_app_shell.dart';
import '../../features/dashboard/presentation/role_landing_screen.dart';
import '../../features/plants/presentation/plant_details_screen.dart';
import '../../features/plants/presentation/plant_directory_screen.dart';
import '../../features/plants/presentation/plant_form_screen.dart';
import '../../features/default_team/presentation/default_team_screen.dart';
import '../../features/users/presentation/user_details_screen.dart';
import '../../features/users/presentation/user_directory_screen.dart';
import '../../features/users/presentation/user_form_screen.dart';
import '../../features/products/presentation/product_details_screen.dart';
import '../../features/products/presentation/product_directory_screen.dart';
import '../../features/products/presentation/product_form_screen.dart';
import '../../features/workers/presentation/worker_details_screen.dart';
import '../../features/workers/presentation/worker_directory_screen.dart';
import '../../features/workers/presentation/worker_form_screen.dart';
import '../../features/workforce/presentation/workforce_assignment_screen.dart';
import '../../features/workforce/presentation/workforce_assignment_form_screen.dart';
import '../../features/workforce/presentation/workforce_history_screen.dart';
import '../../features/workforce/presentation/workforce_assignment_details_screen.dart';

class RouterRefreshNotifier extends ChangeNotifier {
  void refresh() {
    notifyListeners();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = RouterRefreshNotifier();

  Future.microtask(() {
    ref.read(authProvider.notifier).restoreSession();
  });

  // Refresh navigation whenever authentication state changes.
  ref.listen<AuthState>(authProvider, (previous, next) {
    refreshNotifier.refresh();
  });

  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshNotifier,

    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final currentPath = state.matchedLocation;

      // Wait until saved session restoration finishes.
      if (authState.status == AuthStatus.initializing) {
        return '/splash';
      }

      // Unauthenticated users can access only login.
      if (!authState.isAuthenticated) {
        return currentPath == '/login' ? null : '/login';
      }

      final dashboardPath = _getDashboardPath(
        authState.roles,
        preferredRole: authState.role,
      );

      if (dashboardPath == null) {
        return currentPath == '/unsupported-role'
            ? null
            : '/unsupported-role';
      }

      // Plant management: Super Admin only.
      if (currentPath.startsWith('/super-admin/plants')) {
        if (!authState.hasRole('SUPER_ADMIN')) return dashboardPath;

        if (!_isDeclaredPlantPath(currentPath)) {
          return '/super-admin/plants';
        }

        return null;
      }

      // User management: Super Admin only.
      if (currentPath.startsWith('/super-admin/users')) {
        if (!authState.hasRole('SUPER_ADMIN')) return dashboardPath;

        if (!_isDeclaredUserPath(currentPath)) {
          return '/super-admin/users';
        }

        return null;
      }

      // Product management: Super Admin only.
      if (currentPath.startsWith('/super-admin/products')) {
        if (!authState.hasRole('SUPER_ADMIN')) return dashboardPath;

        if (!_isDeclaredProductPath(currentPath)) {
          return '/super-admin/products';
        }

        return null;
      }

      // Worker management: Super Admin and Plant Coordinator.
      if (currentPath.startsWith('/workers')) {
        final canManageWorkers =
            authState.hasRole('SUPER_ADMIN') ||
                authState.hasRole('PLANT_COORDINATOR');

        if (!canManageWorkers) return dashboardPath;

        if (!_isDeclaredWorkerPath(currentPath)) {
          return '/workers';
        }

        return null;
      }

      // Workforce management: Super Admin and Plant Coordinator.
      if (currentPath.startsWith('/workforce')) {
        final canManageWorkforce =
            authState.hasRole('SUPER_ADMIN') ||
                authState.hasRole('PLANT_COORDINATOR');

        if (!canManageWorkforce) return dashboardPath;

        if (!_isDeclaredWorkforcePath(currentPath)) {
          return '/workforce';
        }

        return null;
      }

      if (currentPath == '/login' || currentPath == '/') {
        return dashboardPath;
      }

      final requiredRole = _roleForDashboardPath(currentPath);

      if (requiredRole != null && authState.hasRole(requiredRole)) {
        return null;
      }

      if (currentPath != dashboardPath) {
        return dashboardPath;
      }

      return null;
    },

    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        },
      ),

      GoRoute(
        path: '/login',
        builder: (context, state) {
          return const LoginScreen();
        },
      ),

      GoRoute(
        path: '/super-admin',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: RoleLandingScreen(),
          );
        },
      ),

      // Plant management.
      GoRoute(
        path: '/super-admin/plants',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: PlantDirectoryScreen(),
          );
        },
      ),

      GoRoute(
        path: '/super-admin/plants/new',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: PlantFormScreen(),
          );
        },
      ),

      GoRoute(
        path: '/super-admin/plants/:id/edit',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: PlantFormScreen(plantId: id),
          );
        },
      ),

      // Plant default team.
      GoRoute(
        path: '/super-admin/plants/:id/default-team',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: DefaultTeamScreen(plantId: id),
          );
        },
      ),

      GoRoute(
        path: '/super-admin/plants/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: PlantDetailsScreen(plantId: id),
          );
        },
      ),

      // User management.
      GoRoute(
        path: '/super-admin/users',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: UserDirectoryScreen(),
          );
        },
      ),

      GoRoute(
        path: '/super-admin/users/new',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: UserFormScreen(),
          );
        },
      ),

      GoRoute(
        path: '/super-admin/users/:id/edit',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: UserFormScreen(userId: id),
          );
        },
      ),

      GoRoute(
        path: '/super-admin/users/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: UserDetailsScreen(userId: id),
          );
        },
      ),

      // Product management.
      GoRoute(
        path: '/super-admin/products',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: ProductDirectoryScreen(),
          );
        },
      ),

      GoRoute(
        path: '/super-admin/products/new',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: ProductFormScreen(),
          );
        },
      ),

      GoRoute(
        path: '/super-admin/products/:id/edit',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: ProductFormScreen(productId: id),
          );
        },
      ),

      GoRoute(
        path: '/super-admin/products/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: ProductDetailsScreen(productId: id),
          );
        },
      ),

      // Worker management: Super Admin and Plant Coordinator.
      GoRoute(
        path: '/workers',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: WorkerDirectoryScreen(),
          );
        },
      ),

      GoRoute(
        path: '/workers/new',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: WorkerFormScreen(),
          );
        },
      ),

      GoRoute(
        path: '/workers/:id/edit',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: WorkerFormScreen(workerId: id),
          );
        },
      ),

      GoRoute(
        path: '/workers/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: WorkerDetailsScreen(workerId: id),
          );
        },
      ),

      // Workforce management: Super Admin and Plant Coordinator.
      GoRoute(
        path: '/workforce',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: WorkforceAssignmentScreen(),
          );
        },
      ),

      GoRoute(
        path: '/workforce/assign',
        builder: (context, state) {
          final plantId = int.parse(
            state.uri.queryParameters['plantId']!,
          );
          final date = state.uri.queryParameters['date']!;

          return AuthenticatedAppShell(
            child: WorkforceAssignmentFormScreen(
              plantId: plantId,
              date: date,
            ),
          );
        },
      ),

      GoRoute(
        path: '/workforce/history',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: WorkforceHistoryScreen(),
          );
        },
      ),

      GoRoute(
        path: '/workforce/history/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return AuthenticatedAppShell(
            child: WorkforceAssignmentDetailsScreen(
              assignmentId: id,
            ),
          );
        },
      ),

      GoRoute(
        path: '/dispatcher',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: RoleLandingScreen(),
          );
        },
      ),

      GoRoute(
        path: '/plant-coordinator',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: RoleLandingScreen(),
          );
        },
      ),

      GoRoute(
        path: '/supervisor',
        builder: (context, state) {
          return const AuthenticatedAppShell(
            child: RoleLandingScreen(),
          );
        },
      ),

      GoRoute(
        path: '/unsupported-role',
        builder: (context, state) {
          return const PlaceholderScreen(
            title: 'Unsupported User Role',
          );
        },
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });

  return router;
});

bool _isDeclaredPlantPath(String path) =>
    path == '/super-admin/plants' ||
        path == '/super-admin/plants/new' ||
        RegExp(
          r'^/super-admin/plants/\d+(/edit|/default-team)?$',
        ).hasMatch(path);

bool _isDeclaredUserPath(String path) =>
    path == '/super-admin/users' ||
        path == '/super-admin/users/new' ||
        RegExp(r'^/super-admin/users/\d+(/edit)?$').hasMatch(path);

bool _isDeclaredProductPath(String path) =>
    path == '/super-admin/products' ||
        path == '/super-admin/products/new' ||
        RegExp(r'^/super-admin/products/\d+(/edit)?$').hasMatch(path);

bool _isDeclaredWorkerPath(String path) =>
    path == '/workers' ||
        path == '/workers/new' ||
        RegExp(r'^/workers/\d+(/edit)?$').hasMatch(path);

bool _isDeclaredWorkforcePath(String path) =>
    path == '/workforce' ||
        path == '/workforce/assign' ||
        path == '/workforce/history' ||
        RegExp(r'^/workforce/history/\d+$').hasMatch(path);

String? _getDashboardPath(
    List<String> roles, {
      String? preferredRole,
    }) {
  final assignedRoles = roles.toSet();

  if (assignedRoles.contains('SUPER_ADMIN')) return '/super-admin';

  final preferredPath = _dashboardPathForRole(preferredRole);

  if (preferredPath != null && assignedRoles.contains(preferredRole)) {
    return preferredPath;
  }

  for (final role in const [
    'DISPATCHER',
    'PLANT_COORDINATOR',
    'SUPERVISOR',
  ]) {
    if (!assignedRoles.contains(role)) continue;

    final path = _dashboardPathForRole(role);
    if (path != null) return path;
  }

  return null;
}

String? _roleForDashboardPath(String path) => switch (path) {
  '/super-admin' => 'SUPER_ADMIN',
  '/dispatcher' => 'DISPATCHER',
  '/plant-coordinator' => 'PLANT_COORDINATOR',
  '/supervisor' => 'SUPERVISOR',
  _ => null,
};

String? _dashboardPathForRole(String? role) {
  switch (role) {
    case 'SUPER_ADMIN':
      return '/super-admin';

    case 'DISPATCHER':
      return '/dispatcher';

    case 'PLANT_COORDINATOR':
      return '/plant-coordinator';

    case 'SUPERVISOR':
      return '/supervisor';

    default:
      return null;
  }
}

// Temporary screen until we build the actual UI.
class PlaceholderScreen extends StatelessWidget {
  final String title;

  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text(title)),
    );
  }
}
