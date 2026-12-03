import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_content_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../features/auth/providers/auth_provider.dart';
import 'role_workspace.dart';

class RoleLandingScreen extends ConsumerWidget {
  const RoleLandingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final workspace = RoleWorkspace.fromRole(authState.role);
    final username = authState.username?.trim().isNotEmpty == true
        ? authState.username!.trim()
        : 'there';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: workspace.title,
          subtitle: workspace.description,
        ),
        const SizedBox(height: AppSpacing.x6),
        AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.x6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 480;
              final icon = Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadii.large),
                ),
                child: Icon(workspace.icon, color: AppColors.primary, size: 28),
              );
              final message = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, $username',
                    style: AppTypography.title.copyWith(
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    'Your ${workspace.roleLabel.toLowerCase()} workspace is ready. '
                    'Operational tools will appear here as they are implemented.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textMuted),
                  ),
                ],
              );

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    icon,
                    const SizedBox(height: AppSpacing.x4),
                    message,
                  ],
                );
              }
              return Row(
                children: [
                  icon,
                  const SizedBox(width: AppSpacing.x5),
                  Expanded(child: message),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.x8),
        AppSectionHeader(
          title: 'Your workspace',
          subtitle: 'You are signed in with the ${workspace.roleLabel} role.',
        ),
        const SizedBox(height: AppSpacing.x4),
        AppContentCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.shield_outlined,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Text(
                  'This shell is ready for role-specific screens. Live production '
                  'information will be shown when its verified API integration is implemented.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
