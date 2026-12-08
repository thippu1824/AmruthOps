
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../users/providers/user_providers.dart';

class SupervisorPickerDialog extends ConsumerStatefulWidget {
  final int plantId;

  const SupervisorPickerDialog({
    super.key,
    required this.plantId,
  });

  @override
  ConsumerState<SupervisorPickerDialog> createState() =>
      _SupervisorPickerDialogState();
}

class _SupervisorPickerDialogState
    extends ConsumerState<SupervisorPickerDialog> {
  final TextEditingController _searchController = TextEditingController();

  int _page = 0;
  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = (
    page: _page,
    size: 20,
    search: _search,
    role: 'SUPERVISOR',
    active: true,
    sortBy: 'username',
    direction: 'ASC',
    );

    final supervisorsAsync = ref.watch(
      userPageProvider((
      query: query,
      plantId: widget.plantId,
      )),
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
        width: 480,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Select Supervisor',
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
                  'Choose an active supervisor for this plant.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF788397),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _search = value.trim();
                    _page = 0;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search supervisors',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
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
              const SizedBox(height: 14),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 150,
                    maxHeight: 360,
                  ),
                  child: supervisorsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (error, stackTrace) => _PickerError(
                      onRetry: () {
                        ref.invalidate(
                          userPageProvider((
                          query: query,
                          plantId: widget.plantId,
                          )),
                        );
                      },
                    ),
                    data: (result) {
                      if (result.content.isEmpty) {
                        return const _PickerEmpty();
                      }

                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: result.content.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: Color(0xFFE9EDF3),
                        ),
                        itemBuilder: (context, index) {
                          final supervisor = result.content[index];

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 5,
                            ),
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE8F3EE),
                              child: Icon(
                                Icons.person_outline,
                                color: Color(0xFF176B4D),
                              ),
                            ),
                            title: Text(
                              supervisor.displayName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF172033),
                              ),
                            ),
                            subtitle: Text(
                              [
                                supervisor.employeeCode,
                                supervisor.username,
                              ]
                                  .whereType<String>()
                                  .where((value) => value.isNotEmpty)
                                  .join(' • '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF788397),
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right,
                              color: Color(0xFF9AA5B5),
                            ),
                            onTap: () {
                              Navigator.pop(context, supervisor.id);
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              supervisorsAsync.when(
                data: (result) {
                  if (result.content.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Row(
                    children: [
                      Text(
                        'Page ${result.page + 1} of '
                            '${result.totalPages == 0 ? 1 : result.totalPages}',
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
                loading: () => const SizedBox.shrink(),
                error: (error, stackTrace) => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerEmpty extends StatelessWidget {
  const _PickerEmpty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_search_outlined,
              size: 34,
              color: Color(0xFF9AA5B5),
            ),
            SizedBox(height: 10),
            Text(
              'No active supervisors found',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF46536A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerError extends StatelessWidget {
  final VoidCallback onRetry;

  const _PickerError({required this.onRetry});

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
            'Unable to load supervisors',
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
