import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
    return ref
        .watch(userDetailsProvider(userId!))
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

  bool get _editing => widget.user != null;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.user?.username);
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppSectionHeader(
        title: _editing ? 'Edit user' : 'Create user',
        subtitle: _editing
            ? 'Update this user’s display name.'
            : 'Create an account and assign one or more roles.',
      ),
      const SizedBox(height: AppSpacing.x5),
      AppContentCard(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_submitError != null) ...[
                Text(
                  _submitError!,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: AppSpacing.x3),
              ],
              if (!_editing) ...[
                TextFormField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    labelText: 'Username',
                    errorText: _fieldErrors['username'],
                  ),
                  maxLength: 50,
                  validator: _validateUsername,
                  onChanged: (_) => _clearFieldError('username'),
                ),
                const SizedBox(height: AppSpacing.x3),
              ] else ...[
                TextFormField(
                  initialValue: widget.user!.username,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Username'),
                ),
                const SizedBox(height: AppSpacing.x3),
              ],
              TextFormField(
                controller: _displayNameController,
                decoration: InputDecoration(
                  labelText: 'Display name',
                  errorText: _fieldErrors['displayName'],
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
              ),
              if (!_editing) ...[
                const SizedBox(height: AppSpacing.x3),
                TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'Temporary password',
                    helperText:
                        'At least 12 characters; maximum 72 UTF-8 bytes.',
                    errorText: _fieldErrors['password'],
                  ),
                  obscureText: true,
                  maxLength: 72,
                  validator: (value) => userPasswordError(value ?? ''),
                  onChanged: (_) => _clearFieldError('password'),
                ),
                const SizedBox(height: AppSpacing.x3),
                Text('Roles', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppSpacing.x1),
                for (final role in supportedUserRoles)
                  CheckboxListTile(
                    value: _selectedRoles.contains(role),
                    contentPadding: EdgeInsets.zero,
                    title: Text(userRoleLabel(role)),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: _saving
                        ? null
                        : (selected) => setState(() {
                            if (selected == true) {
                              _selectedRoles.add(role);
                            } else {
                              _selectedRoles.remove(role);
                            }
                            _rolesError = null;
                          }),
                  ),
                if (_rolesError != null || _fieldErrors['roles'] != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.x2),
                    child: Text(
                      _rolesError ?? _fieldErrors['roles']!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: AppSpacing.x3),
              Wrap(
                spacing: AppSpacing.x3,
                runSpacing: AppSpacing.x3,
                children: [
                  AppPrimaryButton(
                    label: _editing ? 'Save changes' : 'Create user',
                    icon: _editing
                        ? Icons.save_outlined
                        : Icons.person_add_alt_1,
                    isLoading: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                  AppSecondaryButton(
                    label: 'Cancel',
                    onPressed: _saving ? null : () => context.pop(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );

  String? _validateUsername(String? value) {
    final username = value?.trim() ?? '';
    if (username.isEmpty) return 'Enter a username.';
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{2,49}$').hasMatch(username)) {
      return 'Use 3–50 letters, numbers, dots, underscores, or hyphens; start with a letter or number.';
    }
    return null;
  }

  void _clearFieldError(String field) {
    if (!_fieldErrors.containsKey(field) && _submitError == null) return;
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
        if (mounted) context.go('/super-admin/users/${widget.user!.id}');
      } else {
        await repository.create(
          username: _usernameController.text,
          displayName: _displayNameController.text,
          password: _passwordController.text,
          roles: _selectedRoles.toList(growable: false),
        );
        ref.invalidate(userPageProvider);
        if (mounted) context.go('/super-admin/users');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_editing ? 'User updated.' : 'User created.')),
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
      if (mounted) setState(() => _saving = false);
    }
  }
}
