
import 'package:dio/dio.dart';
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
import '../models/workforce_assignment.dart';
import '../providers/workforce_providers.dart';

class WorkforceAssignmentDetailsScreen extends ConsumerStatefulWidget {
  const WorkforceAssignmentDetailsScreen({
    super.key,
    required this.assignmentId,
  });

  final int assignmentId;

  @override
  ConsumerState<WorkforceAssignmentDetailsScreen> createState() =>
      _WorkforceAssignmentDetailsScreenState();
}

class _WorkforceAssignmentDetailsScreenState
    extends ConsumerState<WorkforceAssignmentDetailsScreen> {
  bool _removing = false;

  String _formatDate(DateTime date) {
    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return 'Not available';

    final localDate = date.toLocal();

    return '${MaterialLocalizations.of(context).formatMediumDate(localDate)} '
        '${MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(localDate),
    )}';
  }

  Future<void> _removeAssignment(
      WorkforceAssignment assignment,
      ) async {
    final isSupervisor = assignment.isSupervisor;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isSupervisor
              ? 'Remove Supervisor assignment?'
              : 'Remove Worker assignment?',
        ),
        content: Text(
          isSupervisor
              ? 'Removing ${assignment.supervisorName} from '
              '${assignment.plantName} on '
              '${_formatDate(assignment.assignmentDate)} will also '
              'remove all active Worker assignments linked to this '
              'Supervisor for this plant and date.\n\n'
              'Do you want to continue?'
              : 'Are you sure you want to remove '
              '${assignment.workerName} from ${assignment.plantName} '
              'on ${_formatDate(assignment.assignmentDate)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove assignment'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _removing = true);

    try {
      await ref
          .read(workforceRepositoryProvider)
          .remove(assignment.assignmentId);

      ref.invalidate(
        workforceAssignmentDetailsProvider(widget.assignmentId),
      );

      ref.invalidate(workforceAssignmentPageProvider);

      ref.invalidate(
        plantWorkforceProvider(
          PlantWorkforceQuery(
            plantId: assignment.plantId,
            date: assignment.assignmentDate.toIso8601String().split('T').first,
          ),
        ),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Assignment removed successfully.'),
        ),
      );

      context.pop();
    } on DioException catch (error) {
      if (!mounted) return;

      final responseData = error.response?.data;
      final message = responseData is Map
          ? responseData['message']?.toString()
          : null;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message?.isNotEmpty == true
                ? message!
                : 'Unable to remove assignment. Please try again.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to remove assignment. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _removing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignmentAsync = ref.watch(
      workforceAssignmentDetailsProvider(widget.assignmentId),
    );

    return assignmentAsync.when(
      loading: () => const AppLoadingIndicator(
        message: 'Loading assignment details...',
      ),
      error: (error, stackTrace) => AppErrorState(
        title: 'Assignment could not be loaded',
        message: error.toString(),
        onRetry: () {
          ref.invalidate(
            workforceAssignmentDetailsProvider(widget.assignmentId),
          );
        },
      ),
      data: (assignment) => _buildDetails(assignment),
    );
  }

  Widget _buildDetails(WorkforceAssignment assignment) {
    final isSupervisor = assignment.isSupervisor;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(
              title: 'Assignment Details',
              subtitle: 'View workforce assignment information and status.',
              trailing: AppSecondaryButton(
                label: 'Back',
                icon: Icons.arrow_back_rounded,
                onPressed: () => context.pop(),
              ),
            ),
            const SizedBox(height: AppSpacing.x4),

            _buildStatusCard(assignment),

            const SizedBox(height: AppSpacing.x4),

            _buildAssignmentInformation(assignment),

            const SizedBox(height: AppSpacing.x4),

            _buildPeopleInformation(assignment),

            const SizedBox(height: AppSpacing.x4),

            _buildAuditInformation(assignment),

            if (!assignment.assignmentActive) ...[
              const SizedBox(height: AppSpacing.x4),
              _buildRemovedNotice(),
            ],

            if (assignment.assignmentActive) ...[
              const SizedBox(height: AppSpacing.x4),
              _buildActions(assignment, isSupervisor),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(WorkforceAssignment assignment) {
    final isSupervisor = assignment.isSupervisor;

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x5),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              isSupervisor
                  ? Icons.supervisor_account_outlined
                  : Icons.person_outline_rounded,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(width: AppSpacing.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSupervisor
                      ? assignment.supervisorName ?? 'Supervisor'
                      : assignment.workerName ?? 'Worker',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  isSupervisor
                      ? 'Supervisor assignment'
                      : 'Worker assignment',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          AppStatusBadge(
            label: assignment.assignmentActive ? 'Active' : 'Removed',
            tone: assignment.assignmentActive
                ? AppStatusTone.success
                : AppStatusTone.danger,
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentInformation(
      WorkforceAssignment assignment,
      ) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader(
            title: 'Assignment Information',
            subtitle: 'Basic details of this workforce assignment.',
          ),
          const SizedBox(height: AppSpacing.x3),
          _detailRow(
            Icons.tag_outlined,
            'Assignment ID',
            '#${assignment.assignmentId}',
          ),
          _detailRow(
            Icons.category_outlined,
            'Assignment type',
            assignment.assignmentType,
          ),
          _detailRow(
            Icons.calendar_today_outlined,
            'Assignment date',
            _formatDate(assignment.assignmentDate),
          ),
          _detailRow(
            Icons.factory_outlined,
            'Plant',
            assignment.plantName,
          ),
          _detailRow(
            Icons.numbers_outlined,
            'Plant ID',
            assignment.plantId.toString(),
          ),
        ],
      ),
    );
  }

  Widget _buildPeopleInformation(
      WorkforceAssignment assignment,
      ) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader(
            title: 'People',
            subtitle: 'Supervisor and Worker information.',
          ),
          const SizedBox(height: AppSpacing.x3),
          if (assignment.isSupervisor)
            _detailRow(
              Icons.supervisor_account_outlined,
              'Supervisor',
              assignment.supervisorName ?? 'Not available',
            )
          else ...[
            _detailRow(
              Icons.person_outline_rounded,
              'Worker',
              assignment.workerName ?? 'Not available',
            ),
            _detailRow(
              Icons.supervisor_account_outlined,
              'Supervisor',
              assignment.supervisorName ?? 'Not available',
            ),
          ],
          if (assignment.supervisorId != null)
            _detailRow(
              Icons.badge_outlined,
              'Supervisor ID',
              assignment.supervisorId.toString(),
            ),
          if (assignment.workerId != null)
            _detailRow(
              Icons.badge_outlined,
              'Worker ID',
              assignment.workerId.toString(),
            ),
        ],
      ),
    );
  }

  Widget _buildAuditInformation(
      WorkforceAssignment assignment,
      ) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader(
            title: 'Assignment History',
            subtitle: 'Record creation and update information.',
          ),
          const SizedBox(height: AppSpacing.x3),
          _detailRow(
            Icons.person_outline,
            'Assigned by',
            assignment.assignedBy,
          ),
          _detailRow(
            Icons.schedule_outlined,
            'Created at',
            _formatDateTime(assignment.createdAt),
          ),
          _detailRow(
            Icons.update_outlined,
            'Last updated',
            _formatDateTime(assignment.updatedAt),
          ),
          if (assignment.removedAt != null)
            _detailRow(
              Icons.remove_circle_outline,
              'Removed at',
              _formatDateTime(assignment.removedAt),
            ),
        ],
      ),
    );
  }

  Widget _buildRemovedNotice() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: AppColors.textMuted,
          ),
          SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Text(
              'This assignment has been removed. It is retained in the '
                  'assignment history for reference.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(
      WorkforceAssignment assignment,
      bool isSupervisor,
      ) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Assignment Actions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          if (isSupervisor)
            Text(
              'Removing this Supervisor will also remove all active Worker '
                  'assignments linked to this Supervisor for the same plant '
                  'and date.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
          const SizedBox(height: AppSpacing.x3),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _removing
                  ? null
                  : () => _removeAssignment(assignment),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x4,
                  vertical: AppSpacing.x3,
                ),
              ),
              icon: _removing
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Icon(Icons.person_remove_outlined),
              label: Text(
                _removing ? 'Removing...' : 'Remove assignment',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.x2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 19,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: AppSpacing.x3),
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
