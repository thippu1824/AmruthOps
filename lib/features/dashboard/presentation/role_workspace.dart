import 'package:material_ui/material_ui.dart';

class RoleWorkspace {
  const RoleWorkspace({
    required this.role,
    required this.roleLabel,
    required this.navigationLabel,
    required this.title,
    required this.description,
    required this.icon,
    required this.route,
    required this.navigationDestinations,
  });

  final String role;
  final String roleLabel;
  final String navigationLabel;
  final String title;
  final String description;
  final IconData icon;
  final String route;
  final List<RoleNavigationDestination> navigationDestinations;

  static const superAdmin = RoleWorkspace(
    role: 'SUPER_ADMIN',
    roleLabel: 'Super Admin',
    navigationLabel: 'Dashboard',
    title: 'Super Admin Dashboard',
    description: 'Your organization-wide operations workspace.',
    icon: Icons.dashboard_rounded,
    route: '/super-admin',
    navigationDestinations: [
      (
        label: 'Dashboard',
        route: '/super-admin',
        icon: Icons.dashboard_rounded,
      ),
      (
        label: 'Plants',
        route: '/super-admin/plants',
        icon: Icons.factory_outlined,
      ),
    ],
  );

  static const dispatcher = RoleWorkspace(
    role: 'DISPATCHER',
    roleLabel: 'Dispatcher',
    navigationLabel: 'Dispatcher Home',
    title: 'Dispatcher Workspace',
    description: 'Your production coordination workspace.',
    icon: Icons.local_shipping_outlined,
    route: '/dispatcher',
    navigationDestinations: [
      (
        label: 'Dispatcher Home',
        route: '/dispatcher',
        icon: Icons.local_shipping_outlined,
      ),
    ],
  );

  static const plantCoordinator = RoleWorkspace(
    role: 'PLANT_COORDINATOR',
    roleLabel: 'Plant Coordinator',
    navigationLabel: 'Coordinator Home',
    title: 'Plant Coordinator Workspace',
    description: 'Your plant and workforce coordination workspace.',
    icon: Icons.factory_outlined,
    route: '/plant-coordinator',
    navigationDestinations: [
      (
        label: 'Coordinator Home',
        route: '/plant-coordinator',
        icon: Icons.factory_outlined,
      ),
    ],
  );

  static const supervisor = RoleWorkspace(
    role: 'SUPERVISOR',
    roleLabel: 'Supervisor',
    navigationLabel: 'Supervisor Home',
    title: 'Supervisor Workspace',
    description: 'Your assigned plant operations workspace.',
    icon: Icons.engineering_outlined,
    route: '/supervisor',
    navigationDestinations: [
      (
        label: 'Supervisor Home',
        route: '/supervisor',
        icon: Icons.engineering_outlined,
      ),
    ],
  );

  static const unsupported = RoleWorkspace(
    role: '',
    roleLabel: 'User',
    navigationLabel: 'Home',
    title: 'Workspace',
    description: 'Your AmruthOps workspace.',
    icon: Icons.home_outlined,
    route: '/',
    navigationDestinations: [
      (label: 'Home', route: '/', icon: Icons.home_outlined),
    ],
  );

  static RoleWorkspace fromRole(String? role) => switch (role) {
    'SUPER_ADMIN' => superAdmin,
    'DISPATCHER' => dispatcher,
    'PLANT_COORDINATOR' => plantCoordinator,
    'SUPERVISOR' => supervisor,
    _ => unsupported,
  };
}

typedef RoleNavigationDestination = ({
  String label,
  String route,
  IconData icon,
});
