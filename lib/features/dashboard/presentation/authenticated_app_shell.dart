import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../shared/widgets/amruth_ops_header.dart';
import 'role_workspace.dart';

class AuthenticatedAppShell extends ConsumerWidget {
  const AuthenticatedAppShell({super.key, required this.child});

  final Widget child;
  static const double _navigationRailBreakpoint = 840;
  static const double _contentMaxWidth = 1320;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final workspace = RoleWorkspace.fromRole(authState.role);
    final username = authState.username?.trim().isNotEmpty == true
        ? authState.username!.trim()
        : 'User';

    Future<void> logout() => ref.read(authProvider.notifier).logout();

    return LayoutBuilder(
      builder: (context, constraints) {
        final showRail = constraints.maxWidth >= _navigationRailBreakpoint;
        final padding = constraints.maxWidth >= 1100
            ? AppSpacing.x8
            : constraints.maxWidth >= _navigationRailBreakpoint
            ? AppSpacing.x6
            : AppSpacing.x4;

        return Scaffold(
          appBar: AmruthOpsHeader(
            username: username,
            roleLabel: workspace.roleLabel,
            onLogout: logout,
          ),
          drawer: showRail
              ? null
              : _MobileNavigationDrawer(
                  workspace: workspace,
                  username: username,
                ),
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showRail) _RoleNavigationRail(workspace: workspace),
              Expanded(
                child: ColoredBox(
                  color: AppColors.background,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _contentMaxWidth,
                      ),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(padding),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MobileNavigationDrawer extends StatelessWidget {
  const _MobileNavigationDrawer({
    required this.workspace,
    required this.username,
  });

  final RoleWorkspace workspace;
  final String username;

  @override
  Widget build(BuildContext context) {
    return NavigationDrawer(
      selectedIndex: 0,
      onDestinationSelected: (_) {
        final currentPath = GoRouterState.of(context).uri.path;
        Navigator.of(context).pop();
        if (currentPath != workspace.route) {
          context.go(workspace.route);
        }
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x6,
            AppSpacing.x5,
            AppSpacing.x6,
            AppSpacing.x4,
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primarySoft,
                foregroundColor: AppColors.primary,
                child: Text(username.isEmpty ? 'U' : username[0].toUpperCase()),
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      workspace.roleLabel,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        NavigationDrawerDestination(
          icon: Icon(workspace.icon),
          selectedIcon: Icon(workspace.icon, color: AppColors.primary),
          label: Text(workspace.navigationLabel),
        ),
      ],
    );
  }
}

class _RoleNavigationRail extends StatelessWidget {
  const _RoleNavigationRail({required this.workspace});

  final RoleWorkspace workspace;

  @override
  Widget build(BuildContext context) {
    final extended = MediaQuery.of(context).size.width >= 1120;
    return NavigationRail(
      backgroundColor: AppColors.surface,
      extended: extended,
      minWidth: 76,
      minExtendedWidth: 220,
      labelType: extended ? null : NavigationRailLabelType.all,
      selectedIndex: 0,
      onDestinationSelected: (_) {
        if (GoRouterState.of(context).uri.path != workspace.route) {
          context.go(workspace.route);
        }
      },
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x5),
        child: Icon(Icons.eco_rounded, color: AppColors.primary, size: 26),
      ),
      destinations: [
        NavigationRailDestination(
          icon: Icon(workspace.icon),
          selectedIcon: Icon(workspace.icon, color: AppColors.primary),
          label: Text(workspace.navigationLabel),
        ),
      ],
    );
  }
}
