
import 'package:amruth_ops/features/users/providers/user_providers.dart';
import 'package:amruth_ops/features/workforce/providers/workforce_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/plant_default_team.dart';
import '../providers/default_team_providers.dart';
import 'supervisor_picker_dialog.dart';
import 'worker_picker_dialog.dart';
import '../../workers/providers/worker_providers.dart';

class DefaultTeamScreen extends ConsumerWidget {
  final int plantId;

  const DefaultTeamScreen({
    super.key,
    required this.plantId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamAsync = ref.watch(defaultTeamProvider(plantId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Default Team',
                style: TextStyle(
                  color: Color(0xFF172B4D),
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: () {
                ref.invalidate(defaultTeamProvider(plantId));
              },
            ),
          ],
        ),
        const SizedBox(height: 20),
        teamAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(40),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          ),
          error: (error, stackTrace) => _ErrorState(
            message: 'Unable to load the default team.',
            onRetry: () {
              ref.invalidate(defaultTeamProvider(plantId));
            },
          ),
          data: (team) => _TeamContent(team: team),
        ),
      ],
    );
  }
}

class _TeamContent extends ConsumerWidget {
  final PlantDefaultTeam team;

  const _TeamContent({
    required this.team,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _PlantHeader(team: team),
        const SizedBox(height: 24),

        Row(
          children: [
            const Expanded(
              child: _SectionHeader(
                title: 'Supervisor',
                subtitle: 'Default supervisor assigned to this plant',
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _selectSupervisor(context, ref),
              icon: const Icon(Icons.person_add_alt_1, size: 18),
              label: Text(
                team.supervisor == null ? 'Assign' : 'Change',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        _SupervisorCard(
          supervisor: team.supervisor,
          onRemove: team.supervisor == null
              ? null
              : () => _removeSupervisor(context, ref),
        ),

        const SizedBox(height: 28),

        Row(
          children: [
            Expanded(
              child: _SectionHeader(
                title: 'Workers',
                subtitle: '${team.workers.length} workers in this team',
              ),
            ),
            FilledButton.icon(
              onPressed: () => _addWorkers(context, ref),
              icon: const Icon(Icons.person_add_alt_1, size: 18),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (team.workers.isEmpty)
          const _EmptyWorkers()
        else
          ...team.workers.map(
                (worker) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _WorkerCard(
                worker: worker,
                onRemove: () => _removeWorker(
                  context,
                  ref,
                  worker.id,
                  worker.workerName,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _selectSupervisor(
      BuildContext context,
      WidgetRef ref,
      ) async {
    final selectedSupervisorId = await showDialog<int>(
      context: context,
      builder: (_) => SupervisorPickerDialog(
        plantId: team.plantId,
      ),
    );

    if (selectedSupervisorId == null || !context.mounted) {
      return;
    }

    try {
      await ref.read(defaultTeamRepositoryProvider).assignSupervisor(
        plantId: team.plantId,
        supervisorId: selectedSupervisorId,
      );

      ref.invalidate(defaultTeamProvider(team.plantId));
      ref.invalidate(userPageProvider);
      ref.invalidate(workforceLookupProvider);

      if (!context.mounted) return;

      _showMessage(context, 'Supervisor assigned successfully.');
    } catch (error) {
      if (!context.mounted) return;

      _showMessage(
        context,
        'Unable to assign supervisor. Please try again.',
        isError: true,
      );
    }
  }

  Future<void> _removeSupervisor(
      BuildContext context,
      WidgetRef ref,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Supervisor?'),
        content: const Text(
          'Are you sure you want to remove the default supervisor '
              'from this plant?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB42318),
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await ref
          .read(defaultTeamRepositoryProvider)
          .removeSupervisor(team.plantId);

      ref.invalidate(defaultTeamProvider(team.plantId));
      ref.invalidate(userPageProvider);
      ref.invalidate(workforceLookupProvider);

      if (!context.mounted) return;

      _showMessage(context, 'Supervisor removed successfully.');
    } catch (error) {
      if (!context.mounted) return;

      _showMessage(
        context,
        'Unable to remove supervisor. Please try again.',
        isError: true,
      );
    }
  }

  Future<void> _addWorkers(
      BuildContext context,
      WidgetRef ref,
      ) async {
    final selectedWorkerIds = await showDialog<List<int>>(
      context: context,
      builder: (_) => WorkerPickerDialog(
        existingWorkerIds: team.workers
            .map((worker) => worker.id)
            .toSet(),
      ),
    );

    if (selectedWorkerIds == null ||
        selectedWorkerIds.isEmpty ||
        !context.mounted) {
      return;
    }

    try {
      await ref.read(defaultTeamRepositoryProvider).addWorkers(
        plantId: team.plantId,
        workerIds: selectedWorkerIds,
      );

      ref.invalidate(defaultTeamProvider(team.plantId));
      ref.invalidate(userPageProvider);
      ref.invalidate(workforceLookupProvider);
      ref.invalidate(filteredWorkerPageProvider);

      if (!context.mounted) return;

      _showMessage(
        context,
        '${selectedWorkerIds.length} worker(s) added successfully.',
      );
    } catch (error) {
      if (!context.mounted) return;

      _showMessage(
        context,
        'Unable to add workers. Please check the selection and try again.',
        isError: true,
      );
    }
  }

  Future<void> _removeWorker(
      BuildContext context,
      WidgetRef ref,
      int workerId,
      String workerName,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Worker?'),
        content: Text(
          'Are you sure you want to remove $workerName '
              'from this default team?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB42318),
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await ref.read(defaultTeamRepositoryProvider).removeWorker(
        plantId: team.plantId,
        workerId: workerId,
      );

      ref.invalidate(defaultTeamProvider(team.plantId));
      ref.invalidate(userPageProvider);
      ref.invalidate(workforceLookupProvider);
      ref.invalidate(filteredWorkerPageProvider);

      if (!context.mounted) return;

      _showMessage(context, '$workerName removed successfully.');
    } catch (error) {
      if (!context.mounted) return;

      _showMessage(
        context,
        'Unable to remove worker. Please try again.',
        isError: true,
      );
    }
  }

  void _showMessage(
      BuildContext context,
      String message, {
        bool isError = false,
      }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? const Color(0xFFB42318)
            : const Color(0xFF23865F),
      ),
    );
  }
}

class _PlantHeader extends StatelessWidget {
  final PlantDefaultTeam team;

  const _PlantHeader({
    required this.team,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF174D3A),
            Color(0xFF267653),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PLANT DEFAULT TEAM',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            team.plantName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            team.plantCode,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeaderStat(
                label: 'Workers',
                value: '${team.workers.length}',
              ),
              const SizedBox(width: 28),
              _HeaderStat(
                label: 'Supervisor',
                value: team.supervisor == null ? 'Not assigned' : 'Assigned',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderStat({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF172B4D),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: Color(0xFF667085),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _SupervisorCard extends StatelessWidget {
  final DefaultTeamSupervisor? supervisor;
  final VoidCallback? onRemove;

  const _SupervisorCard({
    required this.supervisor,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    if (supervisor == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: const Row(
          children: [
            Icon(
              Icons.person_outline,
              size: 30,
              color: Color(0xFF98A2B3),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'No supervisor assigned to this plant.',
                style: TextStyle(
                  color: Color(0xFF667085),
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: const Color(0xFFE6F4EC),
            child: Text(
              supervisor!.displayName.isNotEmpty
                  ? supervisor!.displayName[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                color: Color(0xFF23865F),
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  supervisor!.displayName,
                  style: const TextStyle(
                    color: Color(0xFF172B4D),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  supervisor!.employeeCode,
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Default Supervisor',
                  style: TextStyle(
                    color: Color(0xFF23865F),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove supervisor',
            onPressed: onRemove,
            icon: const Icon(
              Icons.delete_outline,
              color: Color(0xFFB42318),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkerCard extends StatelessWidget {
  final DefaultTeamWorker worker;
  final VoidCallback onRemove;

  const _WorkerCard({
    required this.worker,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: const Color(0xFFEAF0FF),
            child: Text(
              worker.workerName.isNotEmpty
                  ? worker.workerName[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                color: Color(0xFF3457A5),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  worker.workerName,
                  style: const TextStyle(
                    color: Color(0xFF172B4D),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  worker.employeeCode,
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 12,
                  ),
                ),
                if (worker.mobileNumber != null &&
                    worker.mobileNumber!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    worker.mobileNumber!,
                    style: const TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove worker',
            onPressed: onRemove,
            icon: const Icon(
              Icons.delete_outline,
              color: Color(0xFFB42318),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyWorkers extends StatelessWidget {
  const _EmptyWorkers();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 30,
      ),
      decoration: _cardDecoration(),
      child: const Column(
        children: [
          Icon(
            Icons.groups_outlined,
            size: 42,
            color: Color(0xFF98A2B3),
          ),
          SizedBox(height: 10),
          Text(
            'No workers added yet',
            style: TextStyle(
              color: Color(0xFF172B4D),
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Add workers to create this plant’s default team.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF667085),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 42,
              color: Color(0xFFB42318),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF475467),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(
      color: const Color(0xFFEAECF0),
    ),
  );
}
