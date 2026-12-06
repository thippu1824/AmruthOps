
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
        onManageDefaultTeam: () {
          context.push('/super-admin/plants/$plantId/default-team');
        },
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
    required this.onManageDefaultTeam,
    required this.onStatusChanged,
  });

  final Plant plant;
  final VoidCallback onEdit;
  final VoidCallback onManageDefaultTeam;
  final ValueChanged<bool> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionHeader(
                  title: 'Plant details',
                  subtitle: 'View and manage plant information.',
                  trailing: AppStatusBadge(
                    label: plant.active ? 'Active' : 'Inactive',
                    tone: plant.active
                        ? AppStatusTone.success
                        : AppStatusTone.neutral,
                  ),
                ),

                const SizedBox(height: AppSpacing.x4),

                _PlantHeroCard(plant: plant),

                const SizedBox(height: AppSpacing.x5),

                _sectionTitle(
                  icon: Icons.info_outline_rounded,
                  title: 'Plant information',
                  subtitle: 'Basic information and identification.',
                ),

                const SizedBox(height: AppSpacing.x3),

                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _PlantInfoCard(
                          icon: Icons.qr_code_rounded,
                          label: 'Plant code',
                          value: plant.plantCode,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                      Expanded(
                        child: _PlantInfoCard(
                          icon: Icons.calendar_today_outlined,
                          label: 'Created on',
                          value: MaterialLocalizations.of(context)
                              .formatMediumDate(plant.createdAt.toLocal()),
                        ),
                      ),
                    ],
                  )
                else
                  Column(
                    children: [
                      _PlantInfoCard(
                        icon: Icons.qr_code_rounded,
                        label: 'Plant code',
                        value: plant.plantCode,
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      _PlantInfoCard(
                        icon: Icons.calendar_today_outlined,
                        label: 'Created on',
                        value: MaterialLocalizations.of(context)
                            .formatMediumDate(plant.createdAt.toLocal()),
                      ),
                    ],
                  ),

                const SizedBox(height: AppSpacing.x3),

                _PlantInfoCard(
                  icon: Icons.notes_rounded,
                  label: 'Description',
                  value: plant.description?.isNotEmpty == true
                      ? plant.description!
                      : 'No description provided',
                  multiline: true,
                ),

                const SizedBox(height: AppSpacing.x5),

                _sectionTitle(
                  icon: Icons.settings_outlined,
                  title: 'Plant actions',
                  subtitle: 'Manage this plant.',
                ),

                const SizedBox(height: AppSpacing.x3),

                AppContentCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppPrimaryButton(
                        label: 'Edit plant details',
                        icon: Icons.edit_outlined,
                        onPressed: onEdit,
                        expand: true,
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      AppPrimaryButton(
                        label: 'Manage Default Team',
                        icon: Icons.groups_outlined,
                        onPressed: onManageDefaultTeam,
                        expand: true,
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      AppSecondaryButton(
                        label: plant.active
                            ? 'Deactivate plant'
                            : 'Activate plant',
                        icon: plant.active
                            ? Icons.pause_circle_outline
                            : Icons.check_circle_outline,
                        onPressed: () => onStatusChanged(!plant.active),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.x3),

                _buildStatusNote(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle({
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
          child: Icon(icon, color: AppColors.primary, size: 20),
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

  Widget _buildStatusNote() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: AppColors.info.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.info.withOpacity(0.18)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.info, size: 19),
          SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Text(
              'Plant status does not remove existing plans or assignments.',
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
}

class _PlantHeroCard extends StatelessWidget {
  const _PlantHeroCard({required this.plant});

  final Plant plant;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.forest, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.factory_outlined,
              size: 34,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: AppSpacing.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plant.plantName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'Plant ID  #${plant.id}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x2,
                    vertical: AppSpacing.x1,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    plant.active ? 'ACTIVE PLANT' : 'INACTIVE PLANT',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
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

class _PlantInfoCard extends StatelessWidget {
  const _PlantInfoCard({
    required this.icon,
    required this.label,
    required this.value,
    this.multiline = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.x2),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 21),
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
                    height: 1.5,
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
