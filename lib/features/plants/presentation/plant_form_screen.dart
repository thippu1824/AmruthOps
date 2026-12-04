
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_async_states.dart';
import '../../../shared/widgets/app_buttons.dart';
import '../../../shared/widgets/app_content_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../data/plant_repository.dart';
import '../models/plant.dart';
import '../providers/plant_providers.dart';

class PlantFormScreen extends ConsumerWidget {
  const PlantFormScreen({super.key, this.plantId});

  final int? plantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (plantId == null) return const _PlantForm();

    return ref.watch(plantDetailsProvider(plantId!)).when(
      loading: () => const SizedBox(
        height: 320,
        child: AppLoadingIndicator(message: 'Loading plant...'),
      ),
      error: (error, stackTrace) => SizedBox(
        height: 320,
        child: AppErrorState(
          title: 'Plant could not be loaded',
          message: error is Exception
              ? error.toString()
              : 'Please check your connection and try again.',
          onRetry: () => ref.invalidate(plantDetailsProvider(plantId!)),
        ),
      ),
      data: (plant) => _PlantForm(plant: plant),
    );
  }
}

class _PlantForm extends ConsumerStatefulWidget {
  const _PlantForm({this.plant});

  final Plant? plant;

  @override
  ConsumerState<_PlantForm> createState() => _PlantFormState();
}

class _PlantFormState extends ConsumerState<_PlantForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  Map<String, String> _fieldErrors = const {};
  String? _submitError;
  bool _saving = false;

  bool get _editing => widget.plant != null;

  @override
  void initState() {
    super.initState();

    _codeController = TextEditingController(
      text: widget.plant?.plantCode,
    );
    _nameController = TextEditingController(
      text: widget.plant?.plantName,
    );
    _descriptionController = TextEditingController(
      text: widget.plant?.description,
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: _editing ? 'Edit plant' : 'Create plant',
          subtitle: _editing
              ? 'Update the plant code, name, or description.'
              : 'Add a new plant to your operations directory.',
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

                      _buildPlantInformationCard(),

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
              Icons.factory_outlined,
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
                  _editing ? 'Plant details' : 'Register a new plant',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  _editing
                      ? 'Keep your plant information accurate and up to date.'
                      : 'Enter the basic information to add this plant to AmruthOps.',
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

  Widget _buildPlantInformationCard() {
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
                  Icons.assignment_outlined,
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
                      'Plant information',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Enter the details below',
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

          _buildFieldLabel('Plant code', required: true),
          const SizedBox(height: AppSpacing.x2),
          TextFormField(
            controller: _codeController,
            decoration: InputDecoration(
              hintText: 'For example, PLANT-01',
              prefixIcon: const Icon(Icons.tag_rounded),
              errorText: _fieldErrors['plantCode'],
              helperText: 'Unique code used to identify this plant.',
            ),
            textCapitalization: TextCapitalization.characters,
            maxLength: 30,
            validator: _validateCode,
            onChanged: (_) => _clearFieldError('plantCode'),
          ),

          const SizedBox(height: AppSpacing.x3),

          _buildFieldLabel('Plant name', required: true),
          const SizedBox(height: AppSpacing.x2),
          TextFormField(
            controller: _nameController,
            decoration: InputDecoration(
              hintText: 'Enter plant name',
              prefixIcon: const Icon(Icons.business_outlined),
              errorText: _fieldErrors['plantName'],
              helperText: 'Use a clear and recognizable plant name.',
            ),
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Enter a plant name.';
              }
              if (value.length > 100) {
                return 'Plant name must be 100 characters or fewer.';
              }
              return null;
            },
            onChanged: (_) => _clearFieldError('plantName'),
          ),

          const SizedBox(height: AppSpacing.x3),

          _buildFieldLabel('Description'),
          const SizedBox(height: AppSpacing.x2),
          TextFormField(
            controller: _descriptionController,
            decoration: InputDecoration(
              hintText: 'Describe this plant or add useful notes...',
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 58),
                child: Icon(Icons.notes_rounded),
              ),
              alignLabelWithHint: true,
              errorText: _fieldErrors['description'],
              helperText: 'Optional. Maximum 1,000 characters.',
            ),
            minLines: 4,
            maxLines: 5,
            maxLength: 1000,
            validator: (value) => value != null && value.length > 1000
                ? 'Description must be 1,000 characters or fewer.'
                : null,
            onChanged: (_) => _clearFieldError('description'),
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
                  'Fields marked with * are mandatory. '
                      'You can add or update the description later.',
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
                label: _editing ? 'Save changes' : 'Create plant',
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
              label: _editing ? 'Save changes' : 'Create plant',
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

    if (code.isEmpty) return 'Enter a plant code.';

    if (code.length > 30 ||
        !RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,29}$').hasMatch(code)) {
      return 'Use 1–30 letters, numbers, dots, underscores, or hyphens.';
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

    final repository = ref.read(plantRepositoryProvider);

    try {
      if (_editing) {
        await repository.update(
          id: widget.plant!.id,
          plantCode: _codeController.text,
          plantName: _nameController.text,
          description: _descriptionController.text,
        );

        ref.invalidate(plantDetailsProvider(widget.plant!.id));
      } else {
        await repository.create(
          plantCode: _codeController.text,
          plantName: _nameController.text,
          description: _descriptionController.text,
        );
      }

      ref.invalidate(plantPageProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _editing ? 'Plant updated.' : 'Plant created.',
          ),
        ),
      );

      if (_editing) {
        context.go('/super-admin/plants/${widget.plant!.id}');
      } else {
        context.go('/super-admin/plants');
      }
    } on PlantRepositoryException catch (error) {
      if (!mounted) return;

      setState(() {
        _submitError = error.message;
        _fieldErrors = error.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _submitError = 'Unable to save the plant. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
