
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
import '../data/worker_repository.dart';
import '../models/worker.dart';
import '../providers/worker_providers.dart';

class WorkerDetailsScreen extends ConsumerWidget {
  const WorkerDetailsScreen({super.key, required this.workerId});

  final int workerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(workerDetailsProvider(workerId)).when(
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
              ref.invalidate(workerDetailsProvider(workerId)),
        ),
      ),
      data: (worker) => _WorkerDetails(
        worker: worker,
        onEdit: () => context.push('/workers/${workerId}/edit'),
        onStatusChanged: (active) async {
          await _changeStatus(context, ref, worker, active);
        },
      ),
    );
  }

  Future<void> _changeStatus(
      BuildContext context,
      WidgetRef ref,
      Worker worker,
      bool active,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(active ? 'Activate worker?' : 'Deactivate worker?'),
        content: Text(
          active
              ? '${worker.workerName} will be marked active.'
              : '${worker.workerName} will be marked inactive.',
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
          .read(workerRepositoryProvider)
          .updateStatus(id: worker.id, active: active);

      ref.invalidate(workerDetailsProvider(worker.id));
      ref.invalidate(workerPageProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            active ? 'Worker activated.' : 'Worker deactivated.',
          ),
        ),
      );
    } on WorkerRepositoryException catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update worker status.')),
      );
    }
  }
}

class _WorkerDetails extends StatelessWidget {
  const _WorkerDetails({
    required this.worker,
    required this.onEdit,
    required this.onStatusChanged,
  });

  final Worker worker;
  final VoidCallback onEdit;
  final ValueChanged<bool> onStatusChanged;

  String _genderLabel(String? gender) {
    switch (gender?.toUpperCase()) {
      case 'MALE':
        return 'Male';
      case 'FEMALE':
        return 'Female';
      case 'OTHER':
        return 'Other';
      default:
        return 'Not provided';
    }
  }

  String _labourOriginLabel(String? labourOrigin) {
    switch (labourOrigin?.toUpperCase()) {
      case 'LOCAL':
        return 'Local';
      case 'OTHER_STATE':
        return 'Other State';
      default:
        return 'Not provided';
    }
  }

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
                  title: 'Worker details',
                  subtitle: 'View and manage worker information.',
                  trailing: AppStatusBadge(
                    label: worker.active ? 'Active' : 'Inactive',
                    tone: worker.active
                        ? AppStatusTone.success
                        : AppStatusTone.neutral,
                  ),
                ),

                const SizedBox(height: AppSpacing.x4),

                _WorkerHeroCard(worker: worker),

                const SizedBox(height: AppSpacing.x5),

                _sectionTitle(
                  icon: Icons.info_outline_rounded,
                  title: 'Worker information',
                  subtitle: 'Basic information and identification.',
                ),

                const SizedBox(height: AppSpacing.x3),

                if (isWide) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _WorkerInfoCard(
                          icon: Icons.badge_outlined,
                          label: 'Employee code',
                          value: worker.employeeCode,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                      Expanded(
                        child: _WorkerInfoCard(
                          icon: Icons.phone_outlined,
                          label: 'Mobile number',
                          value: worker.mobileNumber?.isNotEmpty == true
                              ? worker.mobileNumber!
                              : 'Not provided',
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.x3),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _WorkerInfoCard(
                          icon: Icons.person_outline,
                          label: 'Gender',
                          value: _genderLabel(worker.gender),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                      Expanded(
                        child: _WorkerInfoCard(
                          icon: Icons.location_on_outlined,
                          label: 'Labour origin',
                          value: _labourOriginLabel(worker.labourOrigin),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  _WorkerInfoCard(
                    icon: Icons.badge_outlined,
                    label: 'Employee code',
                    value: worker.employeeCode,
                  ),

                  const SizedBox(height: AppSpacing.x3),

                  _WorkerInfoCard(
                    icon: Icons.phone_outlined,
                    label: 'Mobile number',
                    value: worker.mobileNumber?.isNotEmpty == true
                        ? worker.mobileNumber!
                        : 'Not provided',
                  ),

                  const SizedBox(height: AppSpacing.x3),

                  _WorkerInfoCard(
                    icon: Icons.person_outline,
                    label: 'Gender',
                    value: _genderLabel(worker.gender),
                  ),

                  const SizedBox(height: AppSpacing.x3),

                  _WorkerInfoCard(
                    icon: Icons.location_on_outlined,
                    label: 'Labour origin',
                    value: _labourOriginLabel(worker.labourOrigin),
                  ),
                ],

                const SizedBox(height: AppSpacing.x3),

                _WorkerInfoCard(
                  icon: Icons.calendar_today_outlined,
                  label: 'Created on',
                  value: MaterialLocalizations.of(context)
                      .formatMediumDate(worker.createdAt.toLocal()),
                ),

                const SizedBox(height: AppSpacing.x3),

                _WorkerInfoCard(
                  icon: Icons.update_rounded,
                  label: 'Last updated',
                  value: MaterialLocalizations.of(context)
                      .formatMediumDate(worker.updatedAt.toLocal()),
                ),

                const SizedBox(height: AppSpacing.x5),

                _sectionTitle(
                  icon: Icons.settings_outlined,
                  title: 'Worker actions',
                  subtitle: 'Manage this worker record.',
                ),

                const SizedBox(height: AppSpacing.x3),

                AppContentCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppPrimaryButton(
                        label: 'Edit worker details',
                        icon: Icons.edit_outlined,
                        onPressed: onEdit,
                        expand: true,
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      AppSecondaryButton(
                        label: worker.active
                            ? 'Deactivate worker'
                            : 'Activate worker',
                        icon: worker.active
                            ? Icons.pause_circle_outline
                            : Icons.check_circle_outline,
                        onPressed: () => onStatusChanged(!worker.active),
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
        color: AppColors.info.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.info.withValues(alpha: 0.18),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.info, size: 19),
          SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Text(
              'Deactivating a worker does not delete their record. '
                  'Historical workforce records remain available.',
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

class _WorkerHeroCard extends StatelessWidget {
  const _WorkerHeroCard({required this.worker});

  final Worker worker;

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
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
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
                  worker.workerName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'Worker ID  #${worker.id}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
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
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${worker.active ? 'ACTIVE' : 'INACTIVE'} WORKER',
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

class _WorkerInfoCard extends StatelessWidget {
  const _WorkerInfoCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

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
