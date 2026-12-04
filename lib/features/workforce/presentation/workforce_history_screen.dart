
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_async_states.dart';
import '../../../shared/widgets/app_buttons.dart';
import '../../../shared/widgets/app_content_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../models/workforce_assignment.dart';
import '../models/workforce_lookup.dart';
import '../providers/workforce_providers.dart';

class WorkforceHistoryScreen extends ConsumerStatefulWidget {
  const WorkforceHistoryScreen({super.key});

  @override
  ConsumerState<WorkforceHistoryScreen> createState() =>
      _WorkforceHistoryScreenState();
}

class _WorkforceHistoryScreenState
    extends ConsumerState<WorkforceHistoryScreen> {
  int _page = 0;
  static const int _pageSize = 20;

  String? _assignmentDate;
  String? _startDate;
  String? _endDate;
  int? _plantId;
  int? _supervisorId;
  int? _workerId;
  String? _assignmentType;
  bool? _active;

  bool _removing = false;

  WorkforceHistoryQuery get _query => WorkforceHistoryQuery(
    page: _page,
    size: _pageSize,
    assignmentDate: _assignmentDate,
    startDate: _startDate,
    endDate: _endDate,
    plantId: _plantId,
    supervisorId: _supervisorId,
    workerId: _workerId,
    assignmentType: _assignmentType,
    active: _active,
    sortBy: 'assignmentDate',
    direction: 'DESC',
  );

  void _applyFilters() {
    setState(() => _page = 0);
  }

  void _clearFilters() {
    setState(() {
      _page = 0;
      _assignmentDate = null;
      _startDate = null;
      _endDate = null;
      _plantId = null;
      _supervisorId = null;
      _workerId = null;
      _assignmentType = null;
      _active = null;
    });
  }

  String _formatDate(Object value) {
    final date = value is DateTime
        ? value
        : DateTime.parse(value.toString());

    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  Future<void> _selectDate({
    required String title,
    required String? currentValue,
    required ValueChanged<String?> onSelected,
  }) async {
    final initial = currentValue == null
        ? DateTime.now()
        : DateTime.parse(currentValue);

    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: title,
    );

    if (selected == null || !mounted) return;

    onSelected(
      '${selected.year.toString().padLeft(4, '0')}-'
          '${selected.month.toString().padLeft(2, '0')}-'
          '${selected.day.toString().padLeft(2, '0')}',
    );

    _applyFilters();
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
              'Supervisor for that plant and date. This action cannot '
              'be undone from this screen.'
              : 'Remove ${assignment.workerName} from '
              '${assignment.plantName} on '
              '${_formatDate(assignment.assignmentDate)}?',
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
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to remove assignment: $error'),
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
    final lookupAsync = ref.watch(workforceLookupProvider);
    final historyAsync = ref.watch(
      workforceAssignmentPageProvider(_query),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: 'Workforce Assignment History',
          subtitle:
          'Review, filter and manage Supervisor and Worker assignments.',
          trailing: AppSecondaryButton(
            label: 'Clear filters',
            icon: Icons.filter_alt_off_outlined,
            onPressed: _clearFilters,
          ),
        ),
        const SizedBox(height: AppSpacing.x4),

        lookupAsync.when(
          loading: () => const AppLoadingIndicator(
            message: 'Loading filter options...',
          ),
          error: (error, stackTrace) => AppErrorState(
            title: 'Filter options could not be loaded',
            message: error.toString(),
            onRetry: () => ref.invalidate(workforceLookupProvider),
          ),
          data: (lookup) => _buildFilters(lookup),
        ),

        const SizedBox(height: AppSpacing.x4),

        historyAsync.when(
          loading: () => const AppLoadingIndicator(
            message: 'Loading assignment history...',
          ),
          error: (error, stackTrace) => AppErrorState(
            title: 'Assignment history could not be loaded',
            message: error.toString(),
            onRetry: () {
              ref.invalidate(
                workforceAssignmentPageProvider(_query),
              );
            },
          ),
          data: (result) {
            if (result.content.isEmpty) {
              return const AppEmptyState(
                title: 'No assignments found',
                message:
                'There are no assignments matching the selected filters.',
                icon: Icons.history_outlined,
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${result.totalElements} assignment records',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.x3),
                ...result.content.map(_buildAssignmentCard),
                const SizedBox(height: AppSpacing.x3),
                _buildPagination(
                  currentPage: result.page,
                  totalPages: result.totalPages,
                  isFirst: result.first,
                  isLast: result.last,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildFilters(WorkforceLookup lookup) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.filter_list_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.x2),
              Text(
                'Filter assignments',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),

          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 850
                  ? 3
                  : constraints.maxWidth >= 550
                  ? 2
                  : 1;

              final itemWidth =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;

              return Wrap(
                spacing: 12,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: _buildPlantFilter(lookup.plants),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _buildSupervisorFilter(lookup.supervisors),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _buildWorkerIdFilter(),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _buildAssignmentTypeFilter(),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _buildStatusFilter(),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _buildDateFilter(),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: AppSpacing.x3),

          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Date range filter'),
            leading: const Icon(
              Icons.date_range_outlined,
              color: AppColors.primary,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildRangeDateButton(
                      label: 'Start date',
                      value: _startDate,
                      onPressed: () => _selectDate(
                        title: 'Select start date',
                        currentValue: _startDate,
                        onSelected: (value) {
                          setState(() => _startDate = value);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: _buildRangeDateButton(
                      label: 'End date',
                      value: _endDate,
                      onPressed: () => _selectDate(
                        title: 'Select end date',
                        currentValue: _endDate,
                        onSelected: (value) {
                          setState(() => _endDate = value);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              if (_startDate != null || _endDate != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      setState(() {
                        _startDate = null;
                        _endDate = null;
                      });
                      _applyFilters();
                    },
                    child: const Text('Clear date range'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlantFilter(List<WorkforcePlantOption> plants) {
    return DropdownButtonFormField<int?>(
      initialValue: _plantId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Plant',
        prefixIcon: Icon(Icons.factory_outlined),
      ),
      items: [
        const DropdownMenuItem<int?>(
          value: null,
          child: Text('All plants'),
        ),
        ...plants.map(
              (plant) => DropdownMenuItem<int?>(
            value: plant.id,
            child: Text(
              plant.plantName,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() => _plantId = value);
        _applyFilters();
      },
    );
  }

  Widget _buildSupervisorFilter(
      List<WorkforceSupervisorOption> supervisors,
      ) {
    return DropdownButtonFormField<int?>(
      initialValue: _supervisorId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Supervisor',
        prefixIcon: Icon(Icons.supervisor_account_outlined),
      ),
      items: [
        const DropdownMenuItem<int?>(
          value: null,
          child: Text('All Supervisors'),
        ),
        ...supervisors.map(
              (supervisor) => DropdownMenuItem<int?>(
            value: supervisor.id,
            child: Text(
              supervisor.displayName,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() => _supervisorId = value);
        _applyFilters();
      },
    );
  }

  Widget _buildWorkerIdFilter() {
    return TextFormField(
      initialValue: _workerId?.toString() ?? '',
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: 'Worker ID',
        prefixIcon: const Icon(Icons.person_search_outlined),
        suffixIcon: _workerId == null
            ? null
            : IconButton(
          tooltip: 'Clear Worker filter',
          onPressed: () {
            setState(() => _workerId = null);
            _applyFilters();
          },
          icon: const Icon(Icons.clear),
        ),
      ),
      onFieldSubmitted: (value) {
        final parsed = int.tryParse(value.trim());
        setState(() => _workerId = parsed);
        _applyFilters();
      },
    );
  }

  Widget _buildAssignmentTypeFilter() {
    return DropdownButtonFormField<String?>(
      initialValue: _assignmentType,
      decoration: const InputDecoration(
        labelText: 'Assignment type',
        prefixIcon: Icon(Icons.category_outlined),
      ),
      items: const [
        DropdownMenuItem<String?>(
          value: null,
          child: Text('All types'),
        ),
        DropdownMenuItem<String?>(
          value: 'SUPERVISOR',
          child: Text('Supervisor'),
        ),
        DropdownMenuItem<String?>(
          value: 'WORKER',
          child: Text('Worker'),
        ),
      ],
      onChanged: (value) {
        setState(() => _assignmentType = value);
        _applyFilters();
      },
    );
  }

  Widget _buildStatusFilter() {
    return DropdownButtonFormField<bool?>(
      initialValue: _active,
      decoration: const InputDecoration(
        labelText: 'Assignment status',
        prefixIcon: Icon(Icons.toggle_on_outlined),
      ),
      items: const [
        DropdownMenuItem<bool?>(
          value: null,
          child: Text('All statuses'),
        ),
        DropdownMenuItem<bool?>(
          value: true,
          child: Text('Active'),
        ),
        DropdownMenuItem<bool?>(
          value: false,
          child: Text('Removed'),
        ),
      ],
      onChanged: (value) {
        setState(() => _active = value);
        _applyFilters();
      },
    );
  }

  Widget _buildDateFilter() {
    return InkWell(
      onTap: () => _selectDate(
        title: 'Select assignment date',
        currentValue: _assignmentDate,
        onSelected: (value) {
          setState(() => _assignmentDate = value);
        },
      ),
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Specific date',
          prefixIcon: Icon(Icons.calendar_today_outlined),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _assignmentDate == null
                    ? 'All dates'
                    : _formatDate(_assignmentDate!),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_assignmentDate != null)
              InkWell(
                onTap: () {
                  setState(() => _assignmentDate = null);
                  _applyFilters();
                },
                child: const Icon(Icons.clear, size: 18),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRangeDateButton({
    required String label,
    required String? value,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.calendar_month_outlined),
      label: Text(
        value == null ? label : _formatDate(value),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildAssignmentCard(WorkforceAssignment assignment) {
    final isSupervisor = assignment.isSupervisor;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x3),
      child: AppContentCard(
        padding: const EdgeInsets.all(AppSpacing.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.x2),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isSupervisor
                        ? Icons.supervisor_account_outlined
                        : Icons.person_outline_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isSupervisor
                            ? assignment.supervisorName ?? 'Supervisor'
                            : assignment.workerName ?? 'Worker',
                        style:
                        Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isSupervisor
                            ? 'Supervisor assignment'
                            : 'Worker assignment',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
            const SizedBox(height: AppSpacing.x3),
            const Divider(color: AppColors.outline),
            _detailRow(
              Icons.factory_outlined,
              'Plant',
              assignment.plantName,
            ),
            _detailRow(
              Icons.calendar_today_outlined,
              'Date',
              _formatDate(assignment.assignmentDate),
            ),
            if (!isSupervisor)
              _detailRow(
                Icons.supervisor_account_outlined,
                'Supervisor',
                assignment.supervisorName ?? 'Not available',
              ),
            _detailRow(
              Icons.tag_outlined,
              'Assignment ID',
              '#${assignment.assignmentId}',
            ),
              _detailRow(
                Icons.person_outline,
                'Assigned by',
                assignment.assignedBy!,
              ),
            if (!assignment.assignmentActive)
              _detailRow(
                Icons.remove_circle_outline,
                'Removed at',
                assignment.removedAt!.toLocal().toString().split('.').first,
              ),
            if (assignment.assignmentActive) ...[
              const SizedBox(height: AppSpacing.x3),
              Align(
                alignment: Alignment.centerRight,
                child: AppSecondaryButton(
                  label: 'Remove assignment',
                  icon: Icons.person_remove_outlined,
                  onPressed: _removing
                      ? null
                      : () => _removeAssignment(assignment),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
      child: Row(
        children: [
          Icon(
            icon,
            size: 17,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: AppSpacing.x2),
          SizedBox(
            width: 105,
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

  Widget _buildPagination({
    required int currentPage,
    required int totalPages,
    required bool isFirst,
    required bool isLast,
  }) {
    return AppContentCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x3,
        vertical: AppSpacing.x2,
      ),
      child: Row(
        children: [
          Text(
            'Page ${currentPage + 1} of ${totalPages == 0 ? 1 : totalPages}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Previous page',
            onPressed: isFirst
                ? null
                : () => setState(() => _page = currentPage - 1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          IconButton(
            tooltip: 'Next page',
            onPressed: isLast
                ? null
                : () => setState(() => _page = currentPage + 1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}
