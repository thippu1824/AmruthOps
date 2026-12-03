import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_async_states.dart';
import '../../../shared/widgets/app_buttons.dart';
import '../../../shared/widgets/app_content_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../data/plant_repository.dart';
import '../models/plant.dart';
import '../providers/plant_providers.dart';

class PlantDetailsScreen extends ConsumerWidget {
  const PlantDetailsScreen({super.key, required this.plantId});

  final int plantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plantAsync = ref.watch(plantDetailsProvider(plantId));
    return plantAsync.when(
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
          onRetry: () => ref.invalidate(plantDetailsProvider(plantId)),
        ),
      ),
      data: (plant) => _PlantDetails(
        plant: plant,
        onEdit: () => context.push('/super-admin/plants/$plantId/edit'),
        onStatusChanged: (active) async {
          await _changeStatus(context, ref, plant, active);
        },
      ),
    );
  }

  Future<void> _changeStatus(
    BuildContext context,
    WidgetRef ref,
    Plant plant,
    bool active,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(active ? 'Activate plant?' : 'Deactivate plant?'),
        content: Text(
          active
              ? '${plant.plantName} will be marked active.'
              : '${plant.plantName} will be marked inactive. Existing records will remain.',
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
          .read(plantRepositoryProvider)
          .updateStatus(id: plant.id, active: active);
      ref.invalidate(plantDetailsProvider(plant.id));
      ref.invalidate(plantPageProvider);
    } on PlantRepositoryException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update plant status.')),
      );
    }
  }
}

class _PlantDetails extends StatelessWidget {
  const _PlantDetails({
    required this.plant,
    required this.onEdit,
    required this.onStatusChanged,
  });

  final Plant plant;
  final VoidCallback onEdit;
  final ValueChanged<bool> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: plant.plantName,
          subtitle: 'Plant details',
          trailing: AppStatusBadge(
            label: plant.active ? 'Active' : 'Inactive',
            tone: plant.active ? AppStatusTone.success : AppStatusTone.neutral,
          ),
        ),
        const SizedBox(height: AppSpacing.x5),
        AppContentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DetailRow(label: 'Plant code', value: plant.plantCode),
              const Divider(height: AppSpacing.x6),
              _DetailRow(
                label: 'Description',
                value: plant.description?.isNotEmpty == true
                    ? plant.description!
                    : 'No description provided',
              ),
              const Divider(height: AppSpacing.x6),
              _DetailRow(
                label: 'Created',
                value: MaterialLocalizations.of(context)
                    .formatMediumDate(plant.createdAt.toLocal()),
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
              label: 'Edit plant',
              icon: Icons.edit_outlined,
              onPressed: onEdit,
            ),
            AppSecondaryButton(
              label: plant.active ? 'Deactivate' : 'Activate',
              icon: plant.active ? Icons.pause_circle_outline : Icons.check,
              onPressed: () => onStatusChanged(!plant.active),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x3),
        Text(
          'Plant status does not remove existing plans or assignments.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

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
