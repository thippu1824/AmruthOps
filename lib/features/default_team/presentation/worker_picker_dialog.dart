
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../workers/providers/worker_providers.dart';

class WorkerPickerDialog extends ConsumerStatefulWidget {
  final Set<int> existingWorkerIds;

  const WorkerPickerDialog({
    super.key,
    this.existingWorkerIds = const {},
  });

  @override
  ConsumerState<WorkerPickerDialog> createState() =>
      _WorkerPickerDialogState();
}

class _WorkerPickerDialogState extends ConsumerState<WorkerPickerDialog> {
  final TextEditingController _searchController = TextEditingController();

  final Set<int> _selectedWorkerIds = {};

  Timer? _debounceTimer;

  int _page = 0;
  String _search = '';

  String? _gender;
  String? _labourOrigin;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();

    _debounceTimer = Timer(
      const Duration(milliseconds: 350),
          () {
        if (!mounted) return;

        setState(() {
          _search = value.trim();
          _page = 0;
        });
      },
    );
  }

  void _toggleWorker(int workerId) {
    setState(() {
      if (_selectedWorkerIds.contains(workerId)) {
        _selectedWorkerIds.remove(workerId);
      } else {
        _selectedWorkerIds.add(workerId);
      }
    });
  }

  void _onGenderChanged(String? value) {
    setState(() {
      _gender = value == 'ALL' ? null : value;
      _page = 0;
    });
  }

  void _onLabourOriginChanged(String? value) {
    setState(() {
      _labourOrigin = value == 'ALL' ? null : value;
      _page = 0;
    });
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
        filled: true,
        fillColor: const Color(0xFFF6F7FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          isDense: true,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = (
    query: (
    page: _page,
    size: 20,
    search: _search,
    active: true,
    sortBy: 'workerName',
    direction: 'ASC',
    ),
    gender: _gender,
    labourOrigin: _labourOrigin,
    availableForDefaultTeam: true,
    availableForWorkDate: null,
    );

    final workersAsync = ref.watch(
      filteredWorkerPageProvider(request),
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: SizedBox(
        width: 500,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Add Workers',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF172033),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Select active workers to add to this plant team.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF788397),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Worker search
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search by worker name or employee code',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _debounceTimer?.cancel();
                      _searchController.clear();

                      setState(() {
                        _search = '';
                        _page = 0;
                      });
                    },
                    icon: const Icon(Icons.close),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF6F7FB),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Gender and labour-origin filters
              Row(
                children: [
                  Expanded(
                    child: _buildFilterDropdown(
                      label: 'Gender',
                      value: _gender ?? 'ALL',
                      items: const [
                        DropdownMenuItem(
                          value: 'ALL',
                          child: Text('All'),
                        ),
                        DropdownMenuItem(
                          value: 'MALE',
                          child: Text('Male'),
                        ),
                        DropdownMenuItem(
                          value: 'FEMALE',
                          child: Text('Female'),
                        ),
                        DropdownMenuItem(
                          value: 'OTHER',
                          child: Text('Other'),
                        ),
                      ],
                      onChanged: _onGenderChanged,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildFilterDropdown(
                      label: 'Labour origin',
                      value: _labourOrigin ?? 'ALL',
                      items: const [
                        DropdownMenuItem(
                          value: 'ALL',
                          child: Text('All'),
                        ),
                        DropdownMenuItem(
                          value: 'LOCAL',
                          child: Text('Local'),
                        ),
                        DropdownMenuItem(
                          value: 'OTHER_STATE',
                          child: Text('Other State'),
                        ),
                      ],
                      onChanged: _onLabourOriginChanged,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${_selectedWorkerIds.length} selected',
                  style: const TextStyle(
                    color: Color(0xFF176B4D),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 150,
                    maxHeight: 360,
                  ),
                  child: workersAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (error, stackTrace) => _WorkerPickerError(
                      onRetry: () {
                        ref.invalidate(
                          filteredWorkerPageProvider(request),
                        );
                      },
                    ),
                    data: (result) {
                      final availableWorkers = result.content
                          .where(
                            (worker) => !widget.existingWorkerIds.contains(
                          worker.id,
                        ),
                      )
                          .toList();

                      if (availableWorkers.isEmpty) {
                        return const _WorkerPickerEmpty();
                      }

                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: availableWorkers.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: Color(0xFFE9EDF3),
                        ),
                        itemBuilder: (context, index) {
                          final worker = availableWorkers[index];

                          final selected = _selectedWorkerIds.contains(
                            worker.id,
                          );

                          return CheckboxListTile(
                            value: selected,
                            onChanged: (_) => _toggleWorker(worker.id),
                            controlAffinity: ListTileControlAffinity.trailing,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            activeColor: const Color(0xFF176B4D),
                            secondary: CircleAvatar(
                              backgroundColor: const Color(0xFFEFF2F7),
                              child: Text(
                                worker.workerName.isNotEmpty
                                    ? worker.workerName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  color: Color(0xFF46536A),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(
                              worker.workerName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF172033),
                              ),
                            ),
                            subtitle: Text(
                              [
                                worker.employeeCode,
                                if (worker.mobileNumber != null &&
                                    worker.mobileNumber!.isNotEmpty)
                                  worker.mobileNumber!,
                              ].join(' • '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF788397),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 10),

              workersAsync.when(
                data: (result) {
                  if (result.totalPages <= 1) {
                    return const SizedBox(height: 8);
                  }

                  return Row(
                    children: [
                      Text(
                        'Page ${result.page + 1} of ${result.totalPages}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF788397),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Previous page',
                        onPressed: result.first
                            ? null
                            : () {
                          setState(() {
                            _page = result.page - 1;
                          });
                        },
                        icon: const Icon(Icons.chevron_left),
                      ),
                      IconButton(
                        tooltip: 'Next page',
                        onPressed: result.last
                            ? null
                            : () {
                          setState(() {
                            _page = result.page + 1;
                          });
                        },
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  );
                },
                loading: () => const SizedBox(height: 8),
                error: (error, stackTrace) => const SizedBox(height: 8),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _selectedWorkerIds.isEmpty
                          ? null
                          : () {
                        Navigator.pop(
                          context,
                          _selectedWorkerIds.toList(),
                        );
                      },
                      icon: const Icon(
                        Icons.person_add_alt_1,
                        size: 17,
                      ),
                      label: const Text('Add Selected'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF176B4D),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkerPickerEmpty extends StatelessWidget {
  const _WorkerPickerEmpty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.groups_outlined,
              size: 34,
              color: Color(0xFF9AA5B5),
            ),
            SizedBox(height: 10),
            Text(
              'No available workers found',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF46536A),
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Try another search or check the worker directory.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF788397),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkerPickerError extends StatelessWidget {
  final VoidCallback onRetry;

  const _WorkerPickerError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 32,
            color: Color(0xFF9AA5B5),
          ),
          const SizedBox(height: 10),
          const Text(
            'Unable to load workers',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF46536A),
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
