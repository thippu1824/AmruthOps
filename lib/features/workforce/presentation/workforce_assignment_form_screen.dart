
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

import '../../default_team/models/plant_default_team.dart';
import '../../default_team/providers/default_team_providers.dart';

import '../../workers/models/worker.dart';
import '../../workers/providers/worker_providers.dart';

enum _TeamMode {
  defaultTeam,
  manual,
}

class _SelectedWorker {
  const _SelectedWorker({
    required this.id,
    required this.name,
    required this.employeeCode,
    this.mobileNumber,
    this.gender,
    this.labourOrigin,
  });

  final int id;
  final String name;
  final String employeeCode;
  final String? mobileNumber;
  final String? gender;
  final String? labourOrigin;

  factory _SelectedWorker.fromDefaultTeam(DefaultTeamWorker worker) {
    return _SelectedWorker(
      id: worker.id,
      name: worker.workerName,
      employeeCode: worker.employeeCode,
      mobileNumber: worker.mobileNumber,
      gender: worker.gender,
      labourOrigin: worker.labourOrigin,
    );
  }

  factory _SelectedWorker.fromWorker(Worker worker) {
    return _SelectedWorker(
      id: worker.id,
      name: worker.workerName,
      employeeCode: worker.employeeCode,
      mobileNumber: worker.mobileNumber,
      gender: worker.gender,
      labourOrigin: worker.labourOrigin,
    );
  }
}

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
  _TeamMode _teamMode = _TeamMode.defaultTeam;

  int? _supervisorId;

  final Map<int, _SelectedWorker> _selectedWorkers = {};

  int? _defaultSupervisorId;
  final Map<int, _SelectedWorker> _defaultWorkers = {};

  bool _defaultTeamInitialized = false;
  bool _saving = false;

  String? _submitError;

  int _workerPage = 0;
  static const int _workerPageSize = 20;

  String _workerSearch = '';
  String? _gender;
  String? _labourOrigin;

  DateTime get _assignmentDate => DateTime.parse(widget.date);

  void _initializeDefaultTeam(PlantDefaultTeam team) {
    if (_defaultTeamInitialized) return;

    _defaultTeamInitialized = true;

    _defaultSupervisorId = team.supervisor?.id;

    _defaultWorkers.clear();

    for (final worker in team.workers) {
      final selected = _SelectedWorker.fromDefaultTeam(worker);
      _defaultWorkers[selected.id] = selected;
    }

    if (_teamMode == _TeamMode.defaultTeam) {
      _supervisorId = _defaultSupervisorId;

      _selectedWorkers
        ..clear()
        ..addAll(_defaultWorkers);
    }
  }

  void _selectTeamMode(_TeamMode mode) {
    if (_saving || _teamMode == mode) return;

    setState(() {
      _teamMode = mode;
      _submitError = null;

      if (mode == _TeamMode.defaultTeam) {
        _supervisorId = _defaultSupervisorId;

        _selectedWorkers
          ..clear()
          ..addAll(_defaultWorkers);
      } else {
        _supervisorId = null;
        _selectedWorkers.clear();
      }
    });
  }

  void _removeWorker(int workerId) {
    setState(() {
      _selectedWorkers.remove(workerId);
      _submitError = null;
    });
  }

  void _toggleWorker(Worker worker) {
    setState(() {
      if (_selectedWorkers.containsKey(worker.id)) {
        _selectedWorkers.remove(worker.id);
      } else {
        _selectedWorkers[worker.id] =
            _SelectedWorker.fromWorker(worker);
      }

      _submitError = null;
    });
  }

  void _changeGender(String? value) {
    setState(() {
      _gender = value == 'ALL' ? null : value;
      _workerPage = 0;
    });
  }

  void _changeLabourOrigin(String? value) {
    setState(() {
      _labourOrigin = value == 'ALL' ? null : value;
      _workerPage = 0;
    });
  }

  void _changeSearch(String value) {
    setState(() {
      _workerSearch = value.trim();
      _workerPage = 0;
    });
  }

  Future<void> _submit() async {
    if (_supervisorId == null) {
      setState(() {
        _submitError = 'Please select a Supervisor.';
      });
      return;
    }

    if (_selectedWorkers.isEmpty) {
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
            workerIds: _selectedWorkers.keys.toList(),
          ),
        ],
      );

      await ref.read(workforceRepositoryProvider).bulkAssign(
        request: request,
      );

      ref.invalidate(
        workforceLookupProvider((
        assignmentDate: widget.date,
        plantId: widget.plantId,
        )),
      );
      // Refresh worker availability across all plants and dates.
      ref.invalidate(filteredWorkerPageProvider);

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
    final lookupAsync = ref.watch(workforceLookupProvider((assignmentDate: widget.date,
      plantId: widget.plantId, )),);

    final defaultTeamAsync = ref.watch(
      defaultTeamProvider(widget.plantId),
    );

    final workforceAsync = ref.watch(
      plantWorkforceProvider(
        PlantWorkforceQuery(
          plantId: widget.plantId,
          date: widget.date,
        ),
      ),
    );

    final workerRequest = (
    query: (
    page: _workerPage,
    size: _workerPageSize,
    search: _workerSearch,
    active: true,
    sortBy: 'workerName',
    direction: 'ASC',
    ),
    gender: _gender,
    labourOrigin: _labourOrigin,
    availableForDefaultTeam: null,
    availableForWorkDate: _assignmentDate,
    );

    final workersAsync = ref.watch(
      filteredWorkerPageProvider(workerRequest),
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
        onRetry: () => ref.invalidate(
          workforceLookupProvider((
          assignmentDate: widget.date,
          plantId: widget.plantId, )),),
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

            return defaultTeamAsync.when(
              loading: () => const SizedBox(
                height: 300,
                child: AppLoadingIndicator(
                  message: 'Loading plant default team...',
                ),
              ),
              error: (error, stackTrace) => _buildForm(
                plant: plant,
                supervisors: lookup.supervisors,
                workersAsync: workersAsync,
                workerRequest: workerRequest,
                defaultTeamError: true,
              ),
              data: (team) {
                if (!_defaultTeamInitialized) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted || _defaultTeamInitialized) return;

                    setState(() {
                      _initializeDefaultTeam(team);
                    });
                  });
                }

                return _buildForm(
                  plant: plant,
                  supervisors: lookup.supervisors,
                  workersAsync: workersAsync,
                  workerRequest: workerRequest,
                  defaultTeam: team,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildForm({
    required WorkforcePlantOption plant,
    required List<WorkforceSupervisorOption> supervisors,
    required AsyncValue workersAsync,
    required Object workerRequest,
    PlantDefaultTeam? defaultTeam,
    bool defaultTeamError = false,
  }) {
    final supervisorExists = supervisors.any(
          (supervisor) => supervisor.id == _supervisorId,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(
              title: 'Assign workforce',
              subtitle:
              'Prepare the daily team for ${plant.plantName}.',
            ),

            const SizedBox(height: AppSpacing.x4),

            _buildAssignmentIntro(plant.plantName),

            const SizedBox(height: AppSpacing.x4),

            _buildTeamModeCard(
              defaultTeam: defaultTeam,
              defaultTeamError: defaultTeamError,
            ),

            const SizedBox(height: AppSpacing.x4),

            if (_submitError != null) ...[
              _buildErrorBanner(),
              const SizedBox(height: AppSpacing.x3),
            ],

            _buildSupervisorCard(
              supervisors: supervisors,
              supervisorExists: supervisorExists,
            ),

            const SizedBox(height: AppSpacing.x4),

            _buildSelectedWorkersCard(),

            const SizedBox(height: AppSpacing.x4),

            _buildAvailableWorkersCard(
              workersAsync: workersAsync,
              workerRequest: workerRequest,
            ),

            const SizedBox(height: AppSpacing.x4),

            _buildActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignmentIntro(String plantName) {
    final formattedDate = _assignmentDate;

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

  Widget _buildTeamModeCard({
    required PlantDefaultTeam? defaultTeam,
    required bool defaultTeamError,
  }) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeading(
            icon: Icons.groups_2_outlined,
            title: 'Choose team source',
            subtitle:
            'Start with the permanent team or build a team for this date.',
          ),
          const SizedBox(height: AppSpacing.x3),
          RadioListTile<_TeamMode>(
            value: _TeamMode.defaultTeam,
            groupValue: _teamMode,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Use Permanent Default Team',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              defaultTeamError
                  ? 'Default Team could not be loaded.'
                  : defaultTeam == null
                  ? 'Load the plant’s saved supervisor and workers.'
                  : '${defaultTeam.workers.length} default workers'
                  '${defaultTeam.supervisor == null ? ' · No default supervisor' : ' · Supervisor assigned'}',
            ),
            onChanged: _saving
                ? null
                : (value) {
              if (value != null) _selectTeamMode(value);
            },
          ),
          const Divider(height: 1),
          RadioListTile<_TeamMode>(
            value: _TeamMode.manual,
            groupValue: _teamMode,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Build Team Manually',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Choose a supervisor and workers available on this date.',
            ),
            onChanged: _saving
                ? null
                : (value) {
              if (value != null) _selectTeamMode(value);
            },
          ),
          if (_teamMode == _TeamMode.defaultTeam) ...[
            const SizedBox(height: AppSpacing.x2),
            Text(
              'Changes made below apply only to this daily assignment. '
                  'Your permanent Default Team will not be modified.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.primary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSupervisorCard({
    required List<WorkforceSupervisorOption> supervisors,
    required bool supervisorExists,
  }) {
    final currentSupervisor = supervisors.where(
          (supervisor) => supervisor.id == _supervisorId,
    );

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeading(
            icon: Icons.supervisor_account_outlined,
            title: 'Daily Supervisor',
            subtitle: _teamMode == _TeamMode.defaultTeam
                ? 'You can replace the default supervisor for this date.'
                : 'Select the supervisor for this daily team.',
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
              initialValue: supervisorExists ? _supervisorId : null,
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
          if (_supervisorId != null && !supervisorExists) ...[
            const SizedBox(height: AppSpacing.x2),
            Text(
              'The default supervisor is not available in the active '
                  'supervisor list. Please select another supervisor.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          if (currentSupervisor.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.x2),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _saving
                    ? null
                    : () {
                  setState(() {
                    _supervisorId = null;
                    _submitError = null;
                  });
                },
                icon: const Icon(Icons.person_remove_outlined),
                label: const Text('Remove supervisor'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectedWorkersCard() {
    final selectedWorkers = _selectedWorkers.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeading(
            icon: Icons.groups_outlined,
            title: 'Daily team members',
            subtitle:
            'Review the workers included in this day’s assignment.',
          ),
          const SizedBox(height: AppSpacing.x3),
          Row(
            children: [
              Text(
                '${selectedWorkers.length} selected',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (selectedWorkers.isNotEmpty)
                TextButton(
                  onPressed: _saving
                      ? null
                      : () {
                    setState(() {
                      _selectedWorkers.clear();
                      _submitError = null;
                    });
                  },
                  child: const Text('Remove all'),
                ),
            ],
          ),
          const Divider(color: AppColors.outline),
          if (selectedWorkers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.x3),
              child: Text(
                'No workers selected. Add workers from the available workers list below.',
                textAlign: TextAlign.center,
              ),
            )
          else
            ...selectedWorkers.map(
                  (worker) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                    worker.name.isNotEmpty
                        ? worker.name[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                title: Text(
                  worker.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  [
                    worker.employeeCode,
                    if (worker.gender != null) worker.gender!,
                    if (worker.labourOrigin != null) worker.labourOrigin!,
                  ].join(' · '),
                ),
                trailing: IconButton(
                  tooltip: 'Remove from daily team',
                  onPressed: _saving ? null : () => _removeWorker(worker.id),
                  icon: Icon(
                    Icons.remove_circle_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAvailableWorkersCard({
    required AsyncValue workersAsync,
    required Object workerRequest,
  }) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeading(
            icon: Icons.person_search_outlined,
            title: 'Available workers',
            subtitle:
            'Only active workers not assigned to a permanent team or another plant on this date are listed.',
          ),
          const SizedBox(height: AppSpacing.x3),
          TextField(
            enabled: !_saving,
            onChanged: _changeSearch,
            decoration: InputDecoration(
              hintText: 'Search worker name or employee code',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _workerSearch.isEmpty
                  ? null
                  : IconButton(
                onPressed: _saving
                    ? null
                    : () => _changeSearch(''),
                icon: const Icon(Icons.close),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 500;

              final genderDropdown = _buildFilterDropdown(
                label: 'Gender',
                value: _gender ?? 'ALL',
                items: const [
                  DropdownMenuItem(value: 'ALL', child: Text('All')),
                  DropdownMenuItem(value: 'MALE', child: Text('Male')),
                  DropdownMenuItem(value: 'FEMALE', child: Text('Female')),
                  DropdownMenuItem(value: 'OTHER', child: Text('Other')),
                ],
                onChanged: _changeGender,
              );

              final originDropdown = _buildFilterDropdown(
                label: 'Labour origin',
                value: _labourOrigin ?? 'ALL',
                items: const [
                  DropdownMenuItem(value: 'ALL', child: Text('All')),
                  DropdownMenuItem(value: 'LOCAL', child: Text('Local')),
                  DropdownMenuItem(
                    value: 'OTHER_STATE',
                    child: Text('Other State'),
                  ),
                ],
                onChanged: _changeLabourOrigin,
              );

              if (stacked) {
                return Column(
                  children: [
                    genderDropdown,
                    const SizedBox(height: AppSpacing.x2),
                    originDropdown,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: genderDropdown),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(child: originDropdown),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.x3),
          workersAsync.when(
            loading: () => const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stackTrace) => Column(
              children: [
                const Text('Unable to load available workers.'),
                TextButton(
                  onPressed: () {
                    ref.invalidate(
                      filteredWorkerPageProvider(
                        workerRequest as FilteredWorkerQuery,
                      ),
                    );
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
            data: (page) {
              final workers = page.content;

              if (workers.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(AppSpacing.x4),
                  child: Text(
                    'No available workers match these filters.',
                    textAlign: TextAlign.center,
                  ),
                );
              }

              return Column(
                children: [
                  ...workers.map((worker) {
                    final selected =
                    _selectedWorkers.containsKey(worker.id);

                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: selected,
                      activeColor: AppColors.primary,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        worker.workerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        [
                          worker.employeeCode,
                          if (worker.mobileNumber != null &&
                              worker.mobileNumber!.isNotEmpty)
                            worker.mobileNumber!,
                          if (worker.gender != null) worker.gender!,
                          if (worker.labourOrigin != null)
                            worker.labourOrigin!,
                        ].join(' · '),
                      ),
                      onChanged: _saving
                          ? null
                          : (_) => _toggleWorker(worker),
                    );
                  }),
                  const Divider(color: AppColors.outline),
                  Row(
                    children: [
                      Text(
                        'Page ${page.page + 1} of ${page.totalPages}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Previous page',
                        onPressed: _saving || page.first
                            ? null
                            : () {
                          setState(() {
                            _workerPage--;
                          });
                        },
                        icon: const Icon(Icons.chevron_left),
                      ),
                      IconButton(
                        tooltip: 'Next page',
                        onPressed: _saving || page.last
                            ? null
                            : () {
                          setState(() {
                            _workerPage++;
                          });
                        },
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown({
    required String label,
    required String value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 4,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          isDense: true,
          items: items,
          onChanged: _saving ? null : onChanged,
        ),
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
