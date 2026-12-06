
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_async_states.dart';
import '../../../shared/widgets/app_buttons.dart';
import '../../../shared/widgets/app_content_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../data/worker_repository.dart';
import '../models/worker.dart';
import '../providers/worker_providers.dart';

class WorkerFormScreen extends ConsumerWidget {
  const WorkerFormScreen({super.key, this.workerId});

  final int? workerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (workerId == null) return const _WorkerForm();

    return ref.watch(workerDetailsProvider(workerId!)).when(
      loading: () => const SizedBox(
        height: 320,
        child: AppLoadingIndicator(message: 'Loading worker...'),
      ),
      error: (error, stackTrace) => SizedBox(
        height: 320,
        child: AppErrorState(
          title: 'Worker could not be loaded',
          message: error is Exception
              ? error.toString()
              : 'Please check your connection and try again.',
          onRetry: () =>
              ref.invalidate(workerDetailsProvider(workerId!)),
        ),
      ),
      data: (worker) => _WorkerForm(worker: worker),
    );
  }
}

class _WorkerForm extends ConsumerStatefulWidget {
  const _WorkerForm({this.worker});

  final Worker? worker;

  @override
  ConsumerState<_WorkerForm> createState() => _WorkerFormState();
}

class _WorkerFormState extends ConsumerState<_WorkerForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;

  Map<String, String> _fieldErrors = const {};
  String? _submitError;
  String? _gender;
  String? _labourOrigin;
  bool _saving = false;

  bool get _editing => widget.worker != null;

  @override
  void initState() {
    super.initState();

    _codeController = TextEditingController(
      text: widget.worker?.employeeCode,
    );

    _nameController = TextEditingController(
      text: widget.worker?.workerName,
    );

    _mobileController = TextEditingController(
      text: widget.worker?.mobileNumber,
    );

    _gender = widget.worker?.gender;
    _labourOrigin = widget.worker?.labourOrigin;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: _editing ? 'Edit worker' : 'Create worker',
          subtitle: _editing
              ? 'Update the worker information.'
              : 'Register a new worker in the workforce directory.',
        ),
        const SizedBox(height: AppSpacing.x4),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildIntroCard(),
                const SizedBox(height: AppSpacing.x4),
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_submitError != null) ...[
                        _buildErrorBanner(),
                        const SizedBox(height: AppSpacing.x3),
                      ],
                      _buildWorkerInformationCard(),
                      const SizedBox(height: AppSpacing.x4),
                      _buildFormActions(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.groups_outlined,
              size: 28,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _editing ? 'Worker details' : 'Register a new worker',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  _editing
                      ? 'Keep worker information accurate and up to date.'
                      : 'Enter the basic information to register this worker in AmruthOps.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkerInformationCard() {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.assignment_ind_outlined,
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
                      'Worker information',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Enter the worker details below',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x2,
                  vertical: AppSpacing.x1,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Required *',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          const Divider(color: AppColors.outline),
          const SizedBox(height: AppSpacing.x4),

          // Employee code
          _buildFieldLabel('Employee code', required: true),
          const SizedBox(height: AppSpacing.x2),
          TextFormField(
            controller: _codeController,
            decoration: InputDecoration(
              hintText: 'For example, EMP-001',
              prefixIcon: const Icon(Icons.badge_outlined),
              errorText: _fieldErrors['employeeCode'],
              helperText: 'Unique code used to identify this worker.',
            ),
            textCapitalization: TextCapitalization.characters,
            maxLength: 30,
            validator: _validateCode,
            onChanged: (_) => _clearFieldError('employeeCode'),
          ),

          const SizedBox(height: AppSpacing.x3),

          // Worker name
          _buildFieldLabel('Worker name', required: true),
          const SizedBox(height: AppSpacing.x2),
          TextFormField(
            controller: _nameController,
            decoration: InputDecoration(
              hintText: 'Enter worker name',
              prefixIcon: const Icon(Icons.person_outline_rounded),
              errorText: _fieldErrors['workerName'],
              helperText: 'Enter the worker’s full name.',
            ),
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Enter a worker name.';
              }

              if (value.trim().length > 100) {
                return 'Worker name must be 100 characters or fewer.';
              }

              return null;
            },
            onChanged: (_) => _clearFieldError('workerName'),
          ),

          const SizedBox(height: AppSpacing.x3),

          // Gender
          _buildFieldLabel('Gender', required: true),
          const SizedBox(height: AppSpacing.x2),
          DropdownButtonFormField<String>(
            value: _gender,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.person_outline_rounded),
              hintText: 'Select gender',
              errorText: _fieldErrors['gender'],
            ),
            items: const [
              DropdownMenuItem(
                value: 'MALE',
                child: Text('Male'),
              ),
              DropdownMenuItem(
                value: 'FEMALE',
                child: Text('Female'),
              ),
              DropdownMenuItem(
                value: 'OTHER',
                child: Text('Other'),
              ),
            ],
            validator: (value) =>
            value == null ? 'Please select gender.' : null,
            onChanged: (value) {
              setState(() {
                _gender = value;
                _clearFieldError('gender');
              });
            },
          ),

          const SizedBox(height: AppSpacing.x3),

          // Labour origin
          _buildFieldLabel('Labour origin', required: true),
          const SizedBox(height: AppSpacing.x2),
          DropdownButtonFormField<String>(
            value: _labourOrigin,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.location_on_outlined),
              hintText: 'Select labour origin',
              errorText: _fieldErrors['labourOrigin'],
            ),
            items: const [
              DropdownMenuItem(
                value: 'LOCAL',
                child: Text('Local'),
              ),
              DropdownMenuItem(
                value: 'OTHER_STATE',
                child: Text('Other State'),
              ),
            ],
            validator: (value) =>
            value == null ? 'Please select labour origin.' : null,
            onChanged: (value) {
              setState(() {
                _labourOrigin = value;
                _clearFieldError('labourOrigin');
              });
            },
          ),

          const SizedBox(height: AppSpacing.x3),

          // Mobile number
          _buildFieldLabel('Mobile number'),
          const SizedBox(height: AppSpacing.x2),
          TextFormField(
            controller: _mobileController,
            decoration: InputDecoration(
              hintText: 'Enter 10-digit mobile number',
              prefixIcon: const Icon(Icons.phone_outlined),
              errorText: _fieldErrors['mobileNumber'],
              helperText: 'Optional. Must contain exactly 10 digits.',
            ),
            keyboardType: TextInputType.number,
            maxLength: 10,
            validator: (value) {
              final mobile = value?.trim() ?? '';

              if (mobile.isNotEmpty &&
                  !RegExp(r'^\d{10}$').hasMatch(mobile)) {
                return 'Enter a valid 10-digit mobile number.';
              }

              return null;
            },
            onChanged: (_) => _clearFieldError('mobileNumber'),
          ),

          const SizedBox(height: AppSpacing.x2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 17,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Text(
                  'Workers are workforce records, not application user accounts. '
                      'No login credentials are required.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(
      String label, {
        bool required = false,
      }) {
    return Row(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        if (required)
          Text(
            ' *',
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Text(
              _submitError!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 480;

        if (isMobile) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPrimaryButton(
                label: _editing ? 'Save changes' : 'Create worker',
                icon: _editing ? Icons.save_outlined : Icons.add_rounded,
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: AppSpacing.x2),
              AppSecondaryButton(
                label: 'Cancel',
                onPressed: _saving ? null : () => context.pop(),
              ),
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppSecondaryButton(
              label: 'Cancel',
              onPressed: _saving ? null : () => context.pop(),
            ),
            const SizedBox(width: AppSpacing.x3),
            AppPrimaryButton(
              label: _editing ? 'Save changes' : 'Create worker',
              icon: _editing ? Icons.save_outlined : Icons.add_rounded,
              isLoading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ],
        );
      },
    );
  }

  String? _validateCode(String? value) {
    final code = value?.trim() ?? '';

    if (code.isEmpty) return 'Enter an employee code.';

    if (code.length > 30) {
      return 'Employee code must be 30 characters or fewer.';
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

    setState(() {
      _saving = true;
      _submitError = null;
      _fieldErrors = const {};
    });

    final repository = ref.read(workerRepositoryProvider);

    try {
      final mobileNumber = _mobileController.text.trim();

      if (_editing) {
        await repository.update(
          id: widget.worker!.id,
          employeeCode: _codeController.text.trim(),
          workerName: _nameController.text.trim(),
          mobileNumber: mobileNumber.isEmpty ? null : mobileNumber,
          gender: _gender!,
          labourOrigin: _labourOrigin!,
        );

        ref.invalidate(workerDetailsProvider(widget.worker!.id));
      } else {
        await repository.create(
          employeeCode: _codeController.text.trim(),
          workerName: _nameController.text.trim(),
          mobileNumber: mobileNumber.isEmpty ? null : mobileNumber,
          gender: _gender!,
          labourOrigin: _labourOrigin!,
        );
      }

      ref.invalidate(workerPageProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _editing ? 'Worker updated.' : 'Worker created.',
          ),
        ),
      );

      if (_editing) {
        context.go('/workers/${widget.worker!.id}');
      } else {
        context.go('/workers');
      }
    } on WorkerRepositoryException catch (error) {
      if (!mounted) return;

      setState(() {
        _submitError = error.message;
        _fieldErrors = error.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _submitError = 'Unable to save the worker. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
