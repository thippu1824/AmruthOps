import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

    return ref
        .watch(plantDetailsProvider(plantId!))
        .when(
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
    _codeController = TextEditingController(text: widget.plant?.plantCode);
    _nameController = TextEditingController(text: widget.plant?.plantName);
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
              : 'Add a plant to the directory.',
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
                TextFormField(
                  controller: _codeController,
                  decoration: InputDecoration(
                    labelText: 'Plant code',
                    hintText: 'For example, PLANT-01',
                    errorText: _fieldErrors['plantCode'],
                  ),
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 30,
                  validator: _validateCode,
                  onChanged: (_) => _clearFieldError('plantCode'),
                ),
                const SizedBox(height: AppSpacing.x3),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Plant name',
                    errorText: _fieldErrors['plantName'],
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
                TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: 'Description (optional)',
                    alignLabelWithHint: true,
                    errorText: _fieldErrors['description'],
                  ),
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 1000,
                  validator: (value) => value != null && value.length > 1000
                      ? 'Description must be 1,000 characters or fewer.'
                      : null,
                  onChanged: (_) => _clearFieldError('description'),
                ),
                const SizedBox(height: AppSpacing.x3),
                Wrap(
                  spacing: AppSpacing.x3,
                  runSpacing: AppSpacing.x3,
                  children: [
                    AppPrimaryButton(
                      label: _editing ? 'Save changes' : 'Create plant',
                      icon: _editing ? Icons.save_outlined : Icons.add_rounded,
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
        SnackBar(content: Text(_editing ? 'Plant updated.' : 'Plant created.')),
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
