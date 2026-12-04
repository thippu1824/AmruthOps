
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
import '../models/plant_workforce.dart';
import '../providers/workforce_providers.dart';

class WorkforceAssignmentScreen extends ConsumerStatefulWidget {
  const WorkforceAssignmentScreen({super.key});

  @override
  ConsumerState<WorkforceAssignmentScreen> createState() =>
      _WorkforceAssignmentScreenState();
}

class _WorkforceAssignmentScreenState
    extends ConsumerState<WorkforceAssignmentScreen> {
  int? _selectedPlantId;
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  String get _dateString =>
      '${_selectedDate.year.toString().padLeft(4, '0')}-'
          '${_selectedDate.month.toString().padLeft(2, '0')}-'
          '${_selectedDate.day.toString().padLeft(2, '0')}';

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selected == null || !mounted) return;

    setState(() {
      _selectedDate = DateUtils.dateOnly(selected);
    });
  }

  void _openAssignment(int plantId) {
    context.push(
      '/workforce/assign?plantId=$plantId&date=$_dateString',
    );
  }

  void _openHistory() {
    context.push('/workforce/history');
  }

  @override
  Widget build(BuildContext context) {
    final lookupAsync = ref.watch(workforceLookupProvider);

    return lookupAsync.when(
      loading: () => const SizedBox(
        height: 320,
        child: AppLoadingIndicator(
          message: 'Loading workforce information...',
        ),
      ),
      error: (error, stackTrace) => SizedBox(
        height: 300,
        child: AppErrorState(
          title: 'Workforce information could not be loaded',
          message: error is Exception
              ? error.toString()
              : 'Please check your connection and try again.',
          onRetry: () => ref.invalidate(workforceLookupProvider),
        ),
      ),
      data: (lookup) {
        if (lookup.plants.isEmpty) {
          return const AppEmptyState(
            title: 'No active plants',
            message: 'Activate a plant before assigning its workforce.',
            icon: Icons.factory_outlined,
          );
        }

        final selectedPlantId =
        lookup.plants.any((p) => p.id == _selectedPlantId)
            ? _selectedPlantId!
            : lookup.plants.first.id;

        final selectedPlant = lookup.plants.firstWhere(
              (plant) => plant.id == selectedPlantId,
        );

        final query = PlantWorkforceQuery(
          plantId: selectedPlantId,
          date: _dateString,
        );

        final workforceAsync = ref.watch(
          plantWorkforceProvider(query),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 650;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (compact) ...[
                  const AppSectionHeader(
                    title: 'Workforce Planning',
                    subtitle:
                    'Manage daily Supervisor and Worker assignments.',
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  _buildActions(selectedPlantId, compact: true),
                ] else
                  AppSectionHeader(
                    title: 'Workforce Planning',
                    subtitle:
                    'Manage daily Supervisor and Worker assignments.',
                    trailing: _buildActions(
                      selectedPlantId,
                      compact: false,
                    ),
                  ),

                const SizedBox(height: AppSpacing.x5),

                _buildSelectionCard(
                  plants: lookup.plants,
                  selectedPlantId: selectedPlantId,
                  compact: compact,
                ),

                const SizedBox(height: AppSpacing.x5),

                AppSectionHeader(
                  title: 'Daily workforce',
                  subtitle:
                  '${selectedPlant.plantName} · ${MaterialLocalizations.of(context).formatMediumDate(_selectedDate)}',
                  trailing: AppStatusBadge(
                    label: 'Selected date',
                    tone: AppStatusTone.info,
                  ),
                ),

                const SizedBox(height: AppSpacing.x3),

                workforceAsync.when(
                  loading: () => const SizedBox(
                    height: 220,
                    child: AppLoadingIndicator(
                      message: 'Loading daily assignments...',
                    ),
                  ),
                  error: (error, stackTrace) => SizedBox(
                    height: 250,
                    child: AppErrorState(
                      title: 'Daily assignments could not be loaded',
                      message: error is Exception
                          ? error.toString()
                          : 'Please try again.',
                      onRetry: () {
                        ref.invalidate(
                          plantWorkforceProvider(query),
                        );
                      },
                    ),
                  ),
                  data: (workforce) => _buildWorkforceResults(
                    workforce,
                    compact: compact,
                    plantId: selectedPlantId,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildActions(
      int plantId, {
        required bool compact,
      }) {
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPrimaryButton(
            label: 'Assign workforce',
            icon: Icons.group_add_outlined,
            onPressed: () => _openAssignment(plantId),
            expand: true,
          ),
          const SizedBox(height: AppSpacing.x2),
          AppSecondaryButton(
            label: 'Assignment history',
            icon: Icons.history_rounded,
            onPressed: _openHistory,
            expand: true,
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSecondaryButton(
          label: 'History',
          icon: Icons.history_rounded,
          onPressed: _openHistory,
        ),
        const SizedBox(width: AppSpacing.x2),
        AppPrimaryButton(
          label: 'Assign workforce',
          icon: Icons.group_add_outlined,
          onPressed: () => _openAssignment(plantId),
        ),
      ],
    );
  }

  Widget _buildSelectionCard({
    required List<dynamic> plants,
    required int selectedPlantId,
    required bool compact,
  }) {
    final plantField = DropdownButtonFormField<int>(
      initialValue: selectedPlantId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Select plant',
        prefixIcon: Icon(Icons.factory_outlined),
      ),
      items: plants.map((plant) {
        return DropdownMenuItem<int>(
          value: plant.id as int,
          child: Text(
            '${plant.plantCode} - ${plant.plantName}',
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value == null) return;

        setState(() {
          _selectedPlantId = value;
        });
      },
    );

    final dateField = InkWell(
      onTap: _selectDate,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Assignment date',
          prefixIcon: Icon(Icons.calendar_month_outlined),
          suffixIcon: Icon(Icons.arrow_drop_down_rounded),
        ),
        child: Text(
          MaterialLocalizations.of(context).formatMediumDate(
            _selectedDate,
          ),
        ),
      ),
    );

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: compact
          ? Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          plantField,
          const SizedBox(height: AppSpacing.x3),
          dateField,
        ],
      )
          : Row(
        children: [
          Expanded(child: plantField),
          const SizedBox(width: AppSpacing.x4),
          Expanded(child: dateField),
        ],
      ),
    );
  }

  Widget _buildWorkforceResults(
      PlantWorkforce workforce, {
        required bool compact,
        required int plantId,
      }) {
    if (workforce.supervisorGroups.isEmpty) {
      return AppEmptyState(
        title: 'No workforce assigned',
        message:
        'There are no Supervisor or Worker assignments for this plant on the selected date.',
        icon: Icons.groups_outlined,
        action: AppPrimaryButton(
          label: 'Assign workforce',
          icon: Icons.group_add_outlined,
          onPressed: () => _openAssignment(plantId),
        ),
      );
    }

    final totalWorkers = workforce.supervisorGroups.fold<int>(
      0,
          (total, group) => total + group.workers.length,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummaryCards(
          supervisorCount: workforce.supervisorGroups.length,
          workerCount: totalWorkers,
          compact: compact,
        ),
        const SizedBox(height: AppSpacing.x4),
        Row(
          children: [
            Text(
              'Supervisor groups',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              '${workforce.supervisorGroups.length} '
                  '${workforce.supervisorGroups.length == 1 ? 'group' : 'groups'}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x3),
        ...workforce.supervisorGroups.map(
              (group) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x3),
            child: _SupervisorGroupCard(group: group),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCards({
    required int supervisorCount,
    required int workerCount,
    required bool compact,
  }) {
    final supervisorCard = _SummaryCard(
      icon: Icons.supervisor_account_outlined,
      label: 'Supervisors',
      value: supervisorCount.toString(),
    );

    final workerCard = _SummaryCard(
      icon: Icons.groups_outlined,
      label: 'Workers assigned',
      value: workerCount.toString(),
    );

    if (compact) {
      return Row(
        children: [
          Expanded(child: supervisorCard),
          const SizedBox(width: AppSpacing.x3),
          Expanded(child: workerCard),
        ],
      );
    }

    return Row(
      children: [
        SizedBox(width: 220, child: supervisorCard),
        const SizedBox(width: AppSpacing.x3),
        SizedBox(width: 220, child: workerCard),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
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
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.x2),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 23,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
                Text(
                  label,
                  maxLines: 2,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
}

class _SupervisorGroupCard extends StatelessWidget {
  const _SupervisorGroupCard({
    required this.group,
  });

  final SupervisorGroup group;

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.supervisor_account_outlined,
                  color: AppColors.primary,
                  size: 25,
                ),
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.supervisorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      'Supervisor · ID ${group.supervisorId}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              AppStatusBadge(
                label: '${group.workers.length} workers',
                tone: AppStatusTone.success,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x3),
          const Divider(color: AppColors.outline),
          const SizedBox(height: AppSpacing.x2),
          Row(
            children: [
              const Icon(
                Icons.groups_outlined,
                size: 17,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: AppSpacing.x2),
              Text(
                'Assigned workers',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          if (group.workers.isEmpty)
            Text(
              'No workers assigned to this Supervisor yet.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            )
          else
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: group.workers.map((worker) {
                return Chip(
                  avatar: const Icon(
                    Icons.person_outline_rounded,
                    size: 17,
                  ),
                  label: Text(worker.workerName),
                  backgroundColor: AppColors.surfaceAlt,
                  side: const BorderSide(
                    color: AppColors.outline,
                  ),
                  labelStyle: Theme.of(context).textTheme.bodySmall,
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
