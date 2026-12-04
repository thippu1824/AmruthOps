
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
import '../models/bulk_workforce_assignment_request.dart';
import '../models/workforce_lookup.dart';
import '../providers/workforce_providers.dart';
import '../../workers/models/worker_page.dart';
import '../../workers/providers/worker_providers.dart';

class WorkforceAssignmentFormScreen extends ConsumerStatefulWidget {
  const WorkforceAssignmentFormScreen({
    super.key,
    required this.plantId,
    required this.date,
  });

  final int plantId;
  final String date;

  @override
  ConsumerState<WorkforceAssignmentFormScreen> createState() =>
      _WorkforceAssignmentFormScreenState();
}

class _WorkforceAssignmentFormScreenState
    extends ConsumerState<WorkforceAssignmentFormScreen> {
  int? _supervisorId;
  final Set<int> _selectedWorkerIds = {};

  bool _saving = false;
  String? _submitError;

  static const _workerQuery = (
  page: 0,
  size: 100,
  search: '',
  active: true,
  sortBy: 'workerName',
  direction: 'ASC',
  );

  Future<void> _submit() async {
    if (_supervisorId == null) {
      setState(() {
        _submitError = 'Please select a Supervisor.';
      });
      return;
    }

    if (_selectedWorkerIds.isEmpty) {
      setState(() {
        _submitError = 'Please select at least one Worker.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _submitError = null;
    });

    try {
      final request = BulkWorkforceAssignmentRequest(
        assignmentDate: widget.date,
        plantId: widget.plantId,
        supervisorGroups: [
          BulkSupervisorGroup(
            supervisorId: _supervisorId!,
            workerIds: _selectedWorkerIds.toList(),
          ),
        ],
      );

      await ref.read(workforceRepositoryProvider).bulkAssign(
        request: request,
      );

      ref.invalidate(
        plantWorkforceProvider(
          PlantWorkforceQuery(
            plantId: widget.plantId,
            date: widget.date,
          ),
        ),
      );

      ref.invalidate(workforceAssignmentPageProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Workforce assigned successfully.'),
        ),
      );

      context.pop();
    } on DioException catch (error) {
      if (!mounted) return;

      final responseData = error.response?.data;
      final message = responseData is Map
          ? responseData['message']?.toString()
          : null;

      setState(() {
        _submitError = message?.isNotEmpty == true
            ? message
            : 'Unable to assign workforce. Please try again.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _submitError = 'Unable to assign workforce. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lookupAsync = ref.watch(workforceLookupProvider);

    final workerAsync = ref.watch(
      workerPageProvider(_workerQuery),
    );

    final workforceAsync = ref.watch(
      plantWorkforceProvider(
        PlantWorkforceQuery(
          plantId: widget.plantId,
          date: widget.date,
        ),
      ),
    );

    return lookupAsync.when(
      loading: () => const SizedBox(
        height: 300,
        child: AppLoadingIndicator(
          message: 'Loading assignment options...',
        ),
      ),
      error: (error, stackTrace) => AppErrorState(
        title: 'Assignment options could not be loaded',
        message: error is Exception
            ? error.toString()
            : 'Please try again.',
        onRetry: () => ref.invalidate(workforceLookupProvider),
      ),
      data: (lookup) {
        final plant = lookup.plants
            .where((item) => item.id == widget.plantId)
            .firstOrNull;

        if (plant == null) {
          return const AppEmptyState(
            title: 'Plant not found',
            message: 'The selected plant is unavailable or inactive.',
            icon: Icons.factory_outlined,
          );
        }

        return workforceAsync.when(
          loading: () => const SizedBox(
            height: 300,
            child: AppLoadingIndicator(
              message: 'Checking existing assignments...',
            ),
          ),
          error: (error, stackTrace) => AppErrorState(
            title: 'Existing assignments could not be checked',
            message: error is Exception
                ? error.toString()
                : 'Please try again.',
            onRetry: () {
              ref.invalidate(
                plantWorkforceProvider(
                  PlantWorkforceQuery(
                    plantId: widget.plantId,
                    date: widget.date,
                  ),
                ),
              );
            },
          ),
          data: (workforce) {
            if (workforce.supervisorGroups.isNotEmpty) {
              return _ExistingAssignmentNotice(
                plantName: plant.plantName,
                date: widget.date,
              );
            }

            return workerAsync.when(
              loading: () => const SizedBox(
                height: 260,
                child: AppLoadingIndicator(
                  message: 'Loading active workers...',
                ),
              ),
              error: (error, stackTrace) => AppErrorState(
                title: 'Workers could not be loaded',
                message: error is Exception
                    ? error.toString()
                    : 'Please try again.',
                onRetry: () {
                  ref.invalidate(workerPageProvider(_workerQuery));
                },
              ),
              data: (workerPage) => _buildForm(
                plant: plant,
                supervisors: lookup.supervisors,
                workerPage: workerPage,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildForm({
    required WorkforcePlantOption plant,
    required List<WorkforceSupervisorOption> supervisors,
    required WorkerPage workerPage,
  }) {
    final workers = workerPage.content;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(
              title: 'Assign workforce',
              subtitle:
              'Select a Supervisor and assign Workers to ${plant.plantName}.',
            ),
            const SizedBox(height: AppSpacing.x4),

            _buildAssignmentIntro(plant.plantName),

            const SizedBox(height: AppSpacing.x4),

            if (_submitError != null) ...[
              _buildErrorBanner(),
              const SizedBox(height: AppSpacing.x3),
            ],

            _buildSupervisorCard(supervisors),

            const SizedBox(height: AppSpacing.x4),

            _buildWorkersCard(workers),

            const SizedBox(height: AppSpacing.x4),

            _buildActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignmentIntro(String plantName) {
    final formattedDate = DateTime.parse(widget.date);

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
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.assignment_ind_outlined,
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
                  plantName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  'Assignment date: ${MaterialLocalizations.of(context).formatMediumDate(formattedDate)}',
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

  Widget _buildSupervisorCard(
      List<WorkforceSupervisorOption> supervisors,
      ) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeading(
            icon: Icons.supervisor_account_outlined,
            title: 'Select Supervisor',
            subtitle: 'One Supervisor is allowed per plant and date.',
          ),
          const SizedBox(height: AppSpacing.x4),
          if (supervisors.isEmpty)
            const AppEmptyState(
              title: 'No active Supervisors',
              message: 'An active Supervisor is required for assignment.',
              icon: Icons.person_off_outlined,
            )
          else
            DropdownButtonFormField<int>(
              initialValue: _supervisorId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Supervisor',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              hint: const Text('Choose a Supervisor'),
              items: supervisors.map((supervisor) {
                return DropdownMenuItem<int>(
                  value: supervisor.id,
                  child: Text(
                    supervisor.displayName,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: _saving
                  ? null
                  : (value) {
                setState(() {
                  _supervisorId = value;
                  _submitError = null;
                });
              },
            ),
        ],
      ),
    );
  }

  Widget _buildWorkersCard(List workers) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeading(
            icon: Icons.groups_outlined,
            title: 'Select Workers',
            subtitle: 'Choose the Workers assigned to this Supervisor.',
          ),
          const SizedBox(height: AppSpacing.x3),
          Row(
            children: [
              Text(
                '${_selectedWorkerIds.length} selected',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _saving || workers.isEmpty
                    ? null
                    : () {
                  setState(() {
                    if (_selectedWorkerIds.length == workers.length) {
                      _selectedWorkerIds.clear();
                    } else {
                      _selectedWorkerIds
                        ..clear()
                        ..addAll(
                          workers.map((worker) => worker.id as int),
                        );
                    }
                    _submitError = null;
                  });
                },
                child: Text(
                  _selectedWorkerIds.length == workers.length
                      ? 'Clear selection'
                      : 'Select all',
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.outline),
          if (workers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.x3),
              child: Text(
                'No active Workers are available for assignment.',
                textAlign: TextAlign.center,
              ),
            )
          else
            ...workers.map((worker) {
              final selected = _selectedWorkerIds.contains(worker.id);

              return CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: selected,
                activeColor: AppColors.primary,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  worker.workerName,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  worker.employeeCode,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                onChanged: _saving
                    ? null
                    : (checked) {
                  setState(() {
                    if (checked == true) {
                      _selectedWorkerIds.add(worker.id);
                    } else {
                      _selectedWorkerIds.remove(worker.id);
                    }
                    _submitError = null;
                  });
                },
              );
            }),
        ],
      ),
    );
  }

  Widget _sectionHeading({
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
          child: Icon(
            icon,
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
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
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

  Widget _buildActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 480;

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPrimaryButton(
                label: 'Confirm assignment',
                icon: Icons.check_circle_outline_rounded,
                isLoading: _saving,
                onPressed: _saving ? null : _submit,
                expand: true,
              ),
              const SizedBox(height: AppSpacing.x2),
              AppSecondaryButton(
                label: 'Cancel',
                onPressed: _saving ? null : () => context.pop(),
                expand: true,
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
              label: 'Confirm assignment',
              icon: Icons.check_circle_outline_rounded,
              isLoading: _saving,
              onPressed: _saving ? null : _submit,
            ),
          ],
        );
      },
    );
  }
}

class _ExistingAssignmentNotice extends StatelessWidget {
  const _ExistingAssignmentNotice({
    required this.plantName,
    required this.date,
  });

  final String plantName;
  final String date;

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateTime.parse(date);

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x5),
      child: Column(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.info,
            size: 42,
          ),
          const SizedBox(height: AppSpacing.x3),
          Text(
            'Supervisor already assigned',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            'An active Supervisor group already exists for $plantName on '
                '${MaterialLocalizations.of(context).formatMediumDate(formattedDate)}.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          const Text(
            'To replace the Supervisor, remove the existing assignment first. '
                'Its linked Worker assignments will also be removed.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.x4),
          AppSecondaryButton(
            label: 'Go back',
            icon: Icons.arrow_back_rounded,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}
