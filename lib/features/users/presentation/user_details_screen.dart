
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../shared/widgets/app_async_states.dart';
import '../../../shared/widgets/app_buttons.dart';
import '../../../shared/widgets/app_content_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../data/user_repository.dart';
import '../models/app_user.dart';
import '../models/user_roles.dart';
import '../providers/user_providers.dart';

class UserDetailsScreen extends ConsumerWidget {
  const UserDetailsScreen({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(userDetailsProvider(userId)).when(
      loading: () => const SizedBox(
        height: 320,
        child: AppLoadingIndicator(message: 'Loading user...'),
      ),
      error: (error, stackTrace) => SizedBox(
        height: 260,
        child: AppErrorState(
          title: 'User could not be loaded',
          message: error is Exception
              ? error.toString()
              : 'Please check your connection and try again.',
          onRetry: () => ref.invalidate(userDetailsProvider(userId)),
        ),
      ),
      data: (user) => _UserDetails(
        user: user,
        onEdit: () => context.push('/super-admin/users/$userId/edit'),
        onManageRoles: () => _manageRoles(context, ref, user),
        onStatus: () => _changeStatus(context, ref, user),
        onResetPassword: () => _resetPassword(context, ref, user),
      ),
    );
  }

  Future<void> _manageRoles(
      BuildContext context,
      WidgetRef ref,
      AppUser user,
      ) async {
    final result = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) {
        final selectedRoles = user.roles.toSet();
        var showRequiredError = false;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Manage roles'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final role in supportedUserRoles)
                    CheckboxListTile(
                      value: selectedRoles.contains(role),
                      contentPadding: EdgeInsets.zero,
                      title: Text(userRoleLabel(role)),
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (selected) => setDialogState(() {
                        if (selected == true) {
                          selectedRoles.add(role);
                        } else {
                          selectedRoles.remove(role);
                        }
                        showRequiredError = false;
                      }),
                    ),
                  if (showRequiredError)
                    Text(
                      'At least one role is required.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (selectedRoles.isEmpty) {
                    setDialogState(() => showRequiredError = true);
                    return;
                  }
                  Navigator.of(dialogContext).pop(selectedRoles.toList());
                },
                child: const Text('Save roles'),
              ),
            ],
          ),
        );
      },
    );

    if (result == null) return;

    try {
      await ref
          .read(userRepositoryProvider)
          .updateRoles(id: user.id, roles: result);

      ref.invalidate(userDetailsProvider(user.id));
      ref.invalidate(userPageProvider);

      if (await _logoutIfCurrentUser(ref, user)) return;

      if (context.mounted) {
        _showMessage(context, 'User roles updated.');
      }
    } on UserRepositoryException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Unable to update user roles.');
      }
    }
  }

  Future<void> _changeStatus(
      BuildContext context,
      WidgetRef ref,
      AppUser user,
      ) async {
    final active = !user.active;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(active ? 'Activate user?' : 'Deactivate user?'),
        content: Text(
          active
              ? '${user.displayName} will be able to sign in again.'
              : '${user.displayName} will be unable to sign in. Their refresh tokens will be revoked.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(active ? 'Activate' : 'Deactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref
          .read(userRepositoryProvider)
          .updateStatus(id: user.id, active: active);

      ref.invalidate(userDetailsProvider(user.id));
      ref.invalidate(userPageProvider);

      if (!active && await _logoutIfCurrentUser(ref, user)) return;

      if (context.mounted) {
        _showMessage(context, 'User status updated.');
      }
    } on UserRepositoryException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Unable to update user status.');
      }
    }
  }

  Future<void> _resetPassword(
      BuildContext context,
      WidgetRef ref,
      AppUser user,
      ) async {
    String newPassword = '';
    String? validationError;

    try {
      final password = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            scrollable: true,
            title: const Text('Reset password'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Set a new password for ${user.username}.'),
                  const SizedBox(height: AppSpacing.x3),
                  TextField(
                    autofocus: true,
                    obscureText: true,
                    maxLength: 72,
                    onChanged: (value) {
                      newPassword = value;

                      if (validationError != null) {
                        setDialogState(() {
                          validationError = null;
                        });
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'New password',
                      helperText:
                      'At least 12 characters; maximum 72 UTF-8 bytes.',
                      errorText: validationError,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final error = userPasswordError(newPassword);

                  if (error != null) {
                    setDialogState(() {
                      validationError = error;
                    });
                    return;
                  }

                  Navigator.of(dialogContext).pop(newPassword);
                },
                child: const Text('Reset password'),
              ),
            ],
          ),
        ),
      );

      if (password == null) return;

      await ref
          .read(userRepositoryProvider)
          .resetPassword(id: user.id, password: password);

      if (await _logoutIfCurrentUser(ref, user)) return;

      if (context.mounted) {
        _showMessage(context, 'Password reset.');
      }
    } on UserRepositoryException catch (error) {
      if (context.mounted) {
        _showMessage(context, error.message);
      }
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Unable to reset password.');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _logoutIfCurrentUser(WidgetRef ref, AppUser user) async {
    if (ref.read(authProvider).username != user.username) return false;

    await ref.read(authProvider.notifier).logout();
    return true;
  }
}

class _UserDetails extends StatelessWidget {
  const _UserDetails({
    required this.user,
    required this.onEdit,
    required this.onManageRoles,
    required this.onStatus,
    required this.onResetPassword,
  });

  final AppUser user;
  final VoidCallback onEdit;
  final VoidCallback onManageRoles;
  final VoidCallback onStatus;
  final VoidCallback onResetPassword;

  String _formatGender(String? gender) {
    switch (gender?.toUpperCase()) {
      case 'MALE':
        return 'Male';
      case 'FEMALE':
        return 'Female';
      case 'OTHER':
        return 'Other';
      default:
        return 'Not available';
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 750;
        final cardWidth = isWide
            ? (constraints.maxWidth - AppSpacing.x3) / 2
            : constraints.maxWidth;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionHeader(
                  title: 'User details',
                  subtitle: 'View and manage account information.',
                ),

                const SizedBox(height: AppSpacing.x4),

                _UserHeroCard(user: user),

                const SizedBox(height: AppSpacing.x5),

                _sectionHeading(
                  icon: Icons.person_outline,
                  title: 'Account information',
                  subtitle: 'Personal and account details.',
                ),

                const SizedBox(height: AppSpacing.x3),

                Wrap(
                  spacing: AppSpacing.x3,
                  runSpacing: AppSpacing.x3,
                  children: [
                    _InfoCard(
                      icon: Icons.badge_outlined,
                      label: 'Display name',
                      value: user.displayName,
                      width: cardWidth,
                    ),
                    _InfoCard(
                      icon: Icons.alternate_email,
                      label: 'Username',
                      value: user.username,
                      width: cardWidth,
                    ),
                    _InfoCard(
                      icon: Icons.confirmation_number_outlined,
                      label: 'Employee code',
                      value: user.employeeCode ?? 'Not available',
                      width: cardWidth,
                    ),
                    _InfoCard(
                      icon: Icons.phone_outlined,
                      label: 'Phone number',
                      value: user.phoneNumber ?? 'Not available',
                      width: cardWidth,
                    ),
                    _InfoCard(
                      icon: Icons.person_outline,
                      label: 'Gender',
                      value: _formatGender(user.gender),
                      width: cardWidth,
                    ),
                    _InfoCard(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: user.email ?? 'Not available',
                      width: cardWidth,
                    ),
                    _InfoCard(
                      icon: Icons.calendar_today_outlined,
                      label: 'Account created',
                      value: MaterialLocalizations.of(context)
                          .formatMediumDate(user.createdAt.toLocal()),
                      width: cardWidth,
                    ),
                    _InfoCard(
                      icon: Icons.update_outlined,
                      label: 'Last updated',
                      value: MaterialLocalizations.of(context)
                          .formatMediumDate(user.updatedAt.toLocal()),
                      width: cardWidth,
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.x5),

                _sectionHeading(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Assigned roles',
                  subtitle: 'Roles currently assigned to this account.',
                ),

                const SizedBox(height: AppSpacing.x3),

                _RolesCard(roles: user.roles),

                const SizedBox(height: AppSpacing.x5),

                _sectionHeading(
                  icon: Icons.settings_outlined,
                  title: 'Account actions',
                  subtitle: 'Manage the user account and access.',
                ),

                const SizedBox(height: AppSpacing.x3),

                _ActionsCard(
                  isWide: isWide,
                  active: user.active,
                  onEdit: onEdit,
                  onManageRoles: onManageRoles,
                  onResetPassword: onResetPassword,
                  onStatus: onStatus,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionHeading({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.x2),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: AppSpacing.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UserHeroCard extends StatelessWidget {
  const _UserHeroCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final initials = user.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.x5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.forest,
            AppColors.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withOpacity(0.25),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              initials.isEmpty ? '?' : initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  '@${user.username}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: AppSpacing.x3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x3,
                    vertical: AppSpacing.x1,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        user.active
                            ? Icons.check_circle
                            : Icons.pause_circle_outline,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: AppSpacing.x1),
                      Text(
                        user.active ? 'ACTIVE ACCOUNT' : 'INACTIVE ACCOUNT',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.width,
  });

  final IconData icon;
  final String label;
  final String value;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: AppContentCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.x2),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: AppColors.primary,
                size: 21,
              ),
            ),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    value,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RolesCard extends StatelessWidget {
  const _RolesCard({required this.roles});

  final List<String> roles;

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.x2),
              Text(
                '${roles.length} assigned role${roles.length == 1 ? '' : 's'}',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x3),
          if (roles.isEmpty)
            const Text(
              'No roles assigned.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            )
          else
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: [
                for (final role in roles)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x3,
                      vertical: AppSpacing.x2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.18),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          color: AppColors.primary,
                          size: 16,
                        ),
                        const SizedBox(width: AppSpacing.x2),
                        Text(
                          userRoleLabel(role),
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ActionsCard extends StatelessWidget {
  const _ActionsCard({
    required this.isWide,
    required this.active,
    required this.onEdit,
    required this.onManageRoles,
    required this.onResetPassword,
    required this.onStatus,
  });

  final bool isWide;
  final bool active;
  final VoidCallback onEdit;
  final VoidCallback onManageRoles;
  final VoidCallback onResetPassword;
  final VoidCallback onStatus;

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isWide)
            Wrap(
              spacing: AppSpacing.x3,
              runSpacing: AppSpacing.x3,
              children: [
                AppPrimaryButton(
                  label: 'Edit user profile',
                  icon: Icons.edit_outlined,
                  onPressed: onEdit,
                ),
                AppSecondaryButton(
                  label: 'Manage roles',
                  icon: Icons.admin_panel_settings_outlined,
                  onPressed: onManageRoles,
                ),
                AppSecondaryButton(
                  label: 'Reset password',
                  icon: Icons.lock_reset_rounded,
                  onPressed: onResetPassword,
                ),
                AppSecondaryButton(
                  label: active ? 'Deactivate user' : 'Activate user',
                  icon: active
                      ? Icons.pause_circle_outline
                      : Icons.check_circle_outline,
                  onPressed: onStatus,
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPrimaryButton(
                  label: 'Edit user profile',
                  icon: Icons.edit_outlined,
                  onPressed: onEdit,
                ),
                const SizedBox(height: AppSpacing.x3),
                AppSecondaryButton(
                  label: 'Manage roles',
                  icon: Icons.admin_panel_settings_outlined,
                  onPressed: onManageRoles,
                ),
                const SizedBox(height: AppSpacing.x3),
                AppSecondaryButton(
                  label: 'Reset password',
                  icon: Icons.lock_reset_rounded,
                  onPressed: onResetPassword,
                ),
                const SizedBox(height: AppSpacing.x3),
                AppSecondaryButton(
                  label: active ? 'Deactivate user' : 'Activate user',
                  icon: active
                      ? Icons.pause_circle_outline
                      : Icons.check_circle_outline,
                  onPressed: onStatus,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
