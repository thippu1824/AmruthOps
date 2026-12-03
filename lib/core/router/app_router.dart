import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/dashboard/presentation/authenticated_app_shell.dart';
import '../../features/dashboard/presentation/role_landing_screen.dart';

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

      final dashboardPath = _getDashboardPath(authState.role);

      if (dashboardPath == null) {
        return currentPath == '/unsupported-role' ? null : '/unsupported-role';
      }

      if (currentPath == '/login' || currentPath == '/') {
        return dashboardPath;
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
          return const AuthenticatedAppShell(child: RoleLandingScreen());
        },
      ),

      GoRoute(
        path: '/dispatcher',
        builder: (context, state) {
          return const AuthenticatedAppShell(child: RoleLandingScreen());
        },
      ),

      GoRoute(
        path: '/plant-coordinator',
        builder: (context, state) {
          return const AuthenticatedAppShell(child: RoleLandingScreen());
        },
      ),

      GoRoute(
        path: '/supervisor',
        builder: (context, state) {
          return const AuthenticatedAppShell(child: RoleLandingScreen());
        },
      ),

      GoRoute(
        path: '/unsupported-role',
        builder: (context, state) {
          return const PlaceholderScreen(title: 'Unsupported User Role');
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

String? _getDashboardPath(String? role) {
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
    return Scaffold(body: Center(child: Text(title)));
  }
}
