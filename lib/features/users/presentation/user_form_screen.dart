
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_async_states.dart';
import '../../../shared/widgets/app_buttons.dart';
import '../../../shared/widgets/app_content_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../data/user_repository.dart';
import '../models/app_user.dart';
import '../models/user_roles.dart';
import '../providers/user_providers.dart';

class UserFormScreen extends ConsumerWidget {
  const UserFormScreen({super.key, this.userId});

  final int? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (userId == null) return const _UserForm();

    return ref.watch(userDetailsProvider(userId!)).when(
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
          onRetry: () => ref.invalidate(userDetailsProvider(userId!)),
        ),
      ),
      data: (user) => _UserForm(user: user),
    );
  }
}

class _UserForm extends ConsumerStatefulWidget {
  const _UserForm({this.user});

  final AppUser? user;

  @override
  ConsumerState<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends ConsumerState<_UserForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _usernameController;
  late final TextEditingController _displayNameController;
  late final TextEditingController _passwordController;

  final Set<String> _selectedRoles = {};

  Map<String, String> _fieldErrors = const {};
  String? _submitError;
  String? _rolesError;

  bool _saving = false;
  bool _showPassword = false;

  bool get _editing => widget.user != null;

  @override
  void initState() {
    super.initState();

    _usernameController = TextEditingController(
      text: widget.user?.username,
    );

    _displayNameController = TextEditingController(
      text: widget.user?.displayName,
    );

    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _displayNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 650;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionHeader(
                  title: _editing ? 'Edit user' : 'Create user',
                  subtitle: _editing
                      ? 'Update this user’s display name.'
                      : 'Create an account and assign one or more roles.',
                ),
                const SizedBox(height: AppSpacing.x5),

                _buildIntroCard(),
                const SizedBox(height: AppSpacing.x4),

                AppContentCard(
                  child: Form(
                    key: _formKey,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.x2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSectionHeading(
                            icon: Icons.person_outline,
                            title: 'Account information',
                            subtitle: 'Enter the user’s basic details.',
                          ),

                          const SizedBox(height: AppSpacing.x4),

                          if (_submitError != null)
                            _buildErrorBanner(_submitError!),

                          if (!_editing)
                            _buildUsernameField()
                          else
                            _buildReadOnlyUsernameField(),

                          const SizedBox(height: AppSpacing.x4),

                          _buildDisplayNameField(),

                          if (!_editing) ...[
                            const SizedBox(height: AppSpacing.x6),
                            const Divider(),
                            const SizedBox(height: AppSpacing.x4),

                            _buildSectionHeading(
                              icon: Icons.lock_outline,
                              title: 'Temporary password',
                              subtitle:
                              'Set the initial password for this account.',
                            ),

                            const SizedBox(height: AppSpacing.x4),

                            _buildPasswordField(),

                            const SizedBox(height: AppSpacing.x2),

                            _buildPasswordInfo(),

                            const SizedBox(height: AppSpacing.x6),
                            const Divider(),
                            const SizedBox(height: AppSpacing.x4),

                            _buildSectionHeading(
                              icon: Icons.admin_panel_settings_outlined,
                              title: 'Assign roles',
                              subtitle:
                              'Select at least one role for this user.',
                            ),

                            const SizedBox(height: AppSpacing.x3),

                            _buildRoleSelection(isWide),
                          ],

                          const SizedBox(height: AppSpacing.x4),

                          if (_rolesError != null ||
                              _fieldErrors['roles'] != null)
                            _buildErrorBanner(
                              _rolesError ?? _fieldErrors['roles']!,
                            ),

                          const SizedBox(height: AppSpacing.x5),
                          const Divider(),
                          const SizedBox(height: AppSpacing.x4),

                          _buildActions(isWide),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.15),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.x3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _editing
                  ? Icons.manage_accounts_outlined
                  : Icons.person_add_alt_1,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _editing ? 'Update user details' : 'New user account',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  _editing
                      ? 'Make changes to the display name of this account.'
                      : 'Add a user account by providing login details and selecting the required roles.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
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
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUsernameField() {
    return TextFormField(
      controller: _usernameController,
      decoration: InputDecoration(
        labelText: 'Username',
        hintText: 'For example, supervisor01',
        prefixIcon: const Icon(Icons.alternate_email),
        errorText: _fieldErrors['username'],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        helperText: '3–50 characters. Letters, numbers, dots, _ and -.',
        alignLabelWithHint: true,
      ),
      maxLength: 50,
      validator: _validateUsername,
      onChanged: (_) => _clearFieldError('username'),
    );
  }

  Widget _buildReadOnlyUsernameField() {
    return TextFormField(
      initialValue: widget.user!.username,
      readOnly: true,
      decoration: InputDecoration(
        labelText: 'Username',
        prefixIcon: const Icon(Icons.alternate_email),
        suffixIcon: const Icon(
          Icons.lock_outline,
          color: AppColors.textMuted,
        ),
        filled: true,
        fillColor: AppColors.surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildDisplayNameField() {
    return TextFormField(
      controller: _displayNameController,
      decoration: InputDecoration(
        labelText: 'Display name',
        hintText: 'Enter full name',
        prefixIcon: const Icon(Icons.badge_outlined),
        errorText: _fieldErrors['displayName'],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      maxLength: 100,
      textCapitalization: TextCapitalization.words,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Enter a display name.';
        }
        if (value.length > 100) {
          return 'Display name must be 100 characters or fewer.';
        }
        return null;
      },
      onChanged: (_) => _clearFieldError('displayName'),
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: !_showPassword,
      decoration: InputDecoration(
        labelText: 'Temporary password',
        hintText: 'Enter a secure password',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _showPassword ? 'Hide password' : 'Show password',
          icon: Icon(
            _showPassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
          onPressed: () {
            setState(() => _showPassword = !_showPassword);
          },
        ),
        errorText: _fieldErrors['password'],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      maxLength: 72,
      validator: (value) => userPasswordError(value ?? ''),
      onChanged: (_) => _clearFieldError('password'),
    );
  }

  Widget _buildPasswordInfo() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: AppColors.info,
          ),
          SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Text(
              'Password must contain at least 12 characters and a maximum of 72 UTF-8 bytes.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSelection(bool isWide) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = isWide ? 2 : 1;
        final itemWidth =
            (constraints.maxWidth - (columns - 1) * AppSpacing.x3) /
                columns;

        return Wrap(
          spacing: AppSpacing.x3,
          runSpacing: AppSpacing.x3,
          children: [
            for (final role in supportedUserRoles)
              SizedBox(
                width: itemWidth,
                child: _buildRoleCard(role),
              ),
          ],
        );
      },
    );
  }

  Widget _buildRoleCard(String role) {
    final selected = _selectedRoles.contains(role);

    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _saving
            ? null
            : () {
          setState(() {
            if (selected) {
              _selectedRoles.remove(role);
            } else {
              _selectedRoles.add(role);
            }
            _rolesError = null;
            _fieldErrors = {..._fieldErrors}..remove('roles');
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x3,
            vertical: AppSpacing.x3,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : AppColors.outline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: selected
                        ? AppColors.primary
                        : AppColors.textMuted,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                  Icons.check,
                  size: 16,
                  color: Colors.white,
                )
                    : null,
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Text(
                  userRoleLabel(role),
                  style: TextStyle(
                    fontWeight:
                    selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 14,
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.text,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle,
                  color: AppColors.primary,
                  size: 19,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x3),
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: AppColors.danger.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.danger.withOpacity(0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(bool isWide) {
    final saveButton = AppPrimaryButton(
      label: _editing ? 'Save changes' : 'Create user',
      icon: _editing
          ? Icons.save_outlined
          : Icons.person_add_alt_1,
      isLoading: _saving,
      onPressed: _saving ? null : _save,
    );

    final cancelButton = AppSecondaryButton(
      label: 'Cancel',
      onPressed: _saving ? null : () => context.pop(),
    );

    if (!isWide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          saveButton,
          const SizedBox(height: AppSpacing.x3),
          cancelButton,
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        cancelButton,
        const SizedBox(width: AppSpacing.x3),
        saveButton,
      ],
    );
  }

  String? _validateUsername(String? value) {
    final username = value?.trim() ?? '';

    if (username.isEmpty) return 'Enter a username.';

    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{2,49}$')
        .hasMatch(username)) {
      return 'Use 3–50 letters, numbers, dots, underscores, or hyphens; start with a letter or number.';
    }

    return null;
  }

  void _clearFieldError(String field) {
    if (!_fieldErrors.containsKey(field) && _submitError == null) {
      return;
    }

    setState(() {
      _fieldErrors = {..._fieldErrors}..remove(field);
      _submitError = null;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_editing && _selectedRoles.isEmpty) {
      setState(() => _rolesError = 'Select at least one role.');
      return;
    }

    setState(() {
      _saving = true;
      _submitError = null;
      _fieldErrors = const {};
      _rolesError = null;
    });

    final repository = ref.read(userRepositoryProvider);

    try {
      if (_editing) {
        await repository.updateDisplayName(
          id: widget.user!.id,
          displayName: _displayNameController.text,
        );

        ref.invalidate(userDetailsProvider(widget.user!.id));
        ref.invalidate(userPageProvider);

        if (mounted) {
          context.go('/super-admin/users/${widget.user!.id}');
        }
      } else {
        await repository.create(
          username: _usernameController.text,
          displayName: _displayNameController.text,
          password: _passwordController.text,
          roles: _selectedRoles.toList(growable: false),
        );

        ref.invalidate(userPageProvider);

        if (mounted) {
          context.go('/super-admin/users');
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _editing ? 'User updated.' : 'User created.',
            ),
          ),
        );
      }
    } on UserRepositoryException catch (error) {
      if (!mounted) return;

      setState(() {
        _submitError = error.message;
        _fieldErrors = error.fieldErrors;

        if (error.fieldErrors.containsKey('roles')) {
          _rolesError = error.fieldErrors['roles'];
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitError = 'Unable to save the user. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}
