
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
  late final TextEditingController _employeeCodeController;
  late final TextEditingController _phoneNumberController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  final Set<String> _selectedRoles = {};

  String? _gender;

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

    _employeeCodeController = TextEditingController(
      text: widget.user?.employeeCode ?? '',
    );

    _phoneNumberController = TextEditingController(
      text: widget.user?.phoneNumber ?? '',
    );

    _emailController = TextEditingController(
      text: widget.user?.email ?? '',
    );

    _passwordController = TextEditingController();

    _gender = widget.user?.gender;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _displayNameController.dispose();
    _employeeCodeController.dispose();
    _phoneNumberController.dispose();
    _emailController.dispose();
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
                      ? 'Update this user’s profile information.'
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

                          const SizedBox(height: AppSpacing.x4),
                          _buildEmployeeCodeField(),

                          const SizedBox(height: AppSpacing.x4),
                          _buildPhoneNumberField(),

                          const SizedBox(height: AppSpacing.x4),
                          _buildGenderField(),

                          const SizedBox(height: AppSpacing.x4),
                          _buildEmailField(),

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
                      ? 'Update the profile information for this account.'
                      : 'Add a user account by providing profile details, login credentials and roles.',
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

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    String? hint,
    String? errorKey,
    String? helper,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      prefixIcon: Icon(icon),
      errorText: errorKey == null ? null : _fieldErrors[errorKey],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Widget _buildUsernameField() {
    return TextFormField(
      controller: _usernameController,
      decoration: _fieldDecoration(
        label: 'Username',
        hint: 'For example, supervisor01',
        icon: Icons.alternate_email,
        errorKey: 'username',
        helper: '3–50 characters. Letters, numbers, dots, _ and -.',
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
      decoration: _fieldDecoration(
        label: 'Display name',
        hint: 'Enter full name',
        icon: Icons.badge_outlined,
        errorKey: 'displayName',
      ),
      maxLength: 100,
      textCapitalization: TextCapitalization.words,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Enter a display name.';
        }
        if (value.trim().length > 100) {
          return 'Display name must be 100 characters or fewer.';
        }
        return null;
      },
      onChanged: (_) => _clearFieldError('displayName'),
    );
  }

  Widget _buildEmployeeCodeField() {
    return TextFormField(
      controller: _employeeCodeController,
      decoration: _fieldDecoration(
        label: 'Employee code',
        hint: 'For example, EMP1001',
        icon: Icons.confirmation_number_outlined,
        errorKey: 'employeeCode',
      ),
      maxLength: 30,
      textCapitalization: TextCapitalization.characters,
      validator: (value) {
        final code = value?.trim() ?? '';
        if (code.isEmpty) return 'Enter an employee code.';
        if (code.length > 30) {
          return 'Employee code must be 30 characters or fewer.';
        }
        return null;
      },
      onChanged: (_) => _clearFieldError('employeeCode'),
    );
  }

  Widget _buildPhoneNumberField() {
    return TextFormField(
      controller: _phoneNumberController,
      decoration: _fieldDecoration(
        label: 'Phone number',
        hint: 'Enter phone number',
        icon: Icons.phone_outlined,
        errorKey: 'phoneNumber',
      ),
      keyboardType: TextInputType.phone,
      maxLength: 20,
      validator: (value) {
        final phone = value?.trim() ?? '';
        if (phone.isEmpty) return 'Enter a phone number.';
        if (phone.length > 20) {
          return 'Phone number must be 20 characters or fewer.';
        }
        return null;
      },
      onChanged: (_) => _clearFieldError('phoneNumber'),
    );
  }

  Widget _buildGenderField() {
    return DropdownButtonFormField<String>(
      value: _gender,
      decoration: _fieldDecoration(
        label: 'Gender',
        icon: Icons.people_outline,
        errorKey: 'gender',
      ),
      items: const [
        DropdownMenuItem(value: 'MALE', child: Text('Male')),
        DropdownMenuItem(value: 'FEMALE', child: Text('Female')),
        DropdownMenuItem(value: 'OTHER', child: Text('Other')),
      ],
      validator: (value) =>
      value == null ? 'Select a gender.' : null,
      onChanged: _saving
          ? null
          : (value) {
        setState(() {
          _gender = value;
          _fieldErrors = {..._fieldErrors}..remove('gender');
          _submitError = null;
        });
      },
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      decoration: _fieldDecoration(
        label: 'Email address',
        hint: 'name@example.com',
        icon: Icons.email_outlined,
        errorKey: 'email',
      ),
      keyboardType: TextInputType.emailAddress,
      textCapitalization: TextCapitalization.none,
      maxLength: 150,
      validator: (value) {
        final email = value?.trim() ?? '';
        if (email.isEmpty) return 'Enter an email address.';
        if (email.length > 150) {
          return 'Email must be 150 characters or fewer.';
        }
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
          return 'Enter a valid email address.';
        }
        return null;
      },
      onChanged: (_) => _clearFieldError('email'),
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
              color: selected ? AppColors.primary : AppColors.outline,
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
      icon: _editing ? Icons.save_outlined : Icons.person_add_alt_1,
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
        await repository.updateProfile(
          id: widget.user!.id,
          displayName: _displayNameController.text,
          employeeCode: _employeeCodeController.text,
          phoneNumber: _phoneNumberController.text,
          gender: _gender!,
          email: _emailController.text,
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
          employeeCode: _employeeCodeController.text,
          phoneNumber: _phoneNumberController.text,
          gender: _gender!,
          email: _emailController.text,
          password: _passwordController.text,
          roles: _selectedRoles.toList(growable: false),
          active: true,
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
