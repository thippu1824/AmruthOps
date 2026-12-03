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
import '../../../shared/widgets/app_status_badge.dart';
import '../data/user_repository.dart';
import '../models/app_user.dart';
import '../models/user_roles.dart';
import '../providers/user_providers.dart';

class UserDetailsScreen extends ConsumerWidget {
  const UserDetailsScreen({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(userDetailsProvider(userId))
      .when(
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
      if (context.mounted) _showMessage(context, 'User roles updated.');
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
      if (context.mounted) _showMessage(context, 'User status updated.');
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
    final controller = TextEditingController();
    String? validationError;
    try {
      final password = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Reset password'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Set a new password for ${user.username}.'),
                const SizedBox(height: AppSpacing.x3),
                TextField(
                  controller: controller,
                  autofocus: true,
                  obscureText: true,
                  maxLength: 72,
                  decoration: InputDecoration(
                    labelText: 'New password',
                    helperText:
                        'At least 12 characters; maximum 72 UTF-8 bytes.',
                    errorText: validationError,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final error = userPasswordError(controller.text);
                  if (error != null) {
                    setDialogState(() => validationError = error);
                    return;
                  }
                  Navigator.of(dialogContext).pop(controller.text);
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
      if (context.mounted) _showMessage(context, 'Password reset.');
    } on UserRepositoryException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) _showMessage(context, 'Unable to reset password.');
    } finally {
      controller.dispose();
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

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppSectionHeader(
        title: user.displayName,
        subtitle: '@${user.username}',
        trailing: AppStatusBadge(
          label: user.active ? 'Active' : 'Inactive',
          tone: user.active ? AppStatusTone.success : AppStatusTone.neutral,
        ),
      ),
      const SizedBox(height: AppSpacing.x5),
      AppContentCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Assigned roles',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.x2),
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: [
                for (final role in user.roles)
                  AppStatusBadge(
                    label: userRoleLabel(role),
                    tone: AppStatusTone.info,
                  ),
              ],
            ),
            const Divider(height: AppSpacing.x6),
            _UserDetailRow(label: 'Username', value: user.username),
            const Divider(height: AppSpacing.x6),
            _UserDetailRow(
              label: 'Created',
              value: MaterialLocalizations.of(context)
                  .formatMediumDate(user.createdAt.toLocal()),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.x5),
      Wrap(
        spacing: AppSpacing.x3,
        runSpacing: AppSpacing.x3,
        children: [
          AppPrimaryButton(
            label: 'Edit display name',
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
            label: user.active ? 'Deactivate user' : 'Activate user',
            icon: user.active ? Icons.pause_circle_outline : Icons.check,
            onPressed: onStatus,
          ),
        ],
      ),
    ],
  );
}

class _UserDetailRow extends StatelessWidget {
  const _UserDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: AppColors.textMuted),
      ),
      const SizedBox(height: AppSpacing.x1),
      Text(value, style: Theme.of(context).textTheme.bodyLarge),
    ],
  );
}
