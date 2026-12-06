
import 'dart:async';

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
import '../models/worker.dart';
import '../models/worker_page.dart';
import '../providers/worker_providers.dart';

class WorkerDirectoryScreen extends ConsumerStatefulWidget {
  const WorkerDirectoryScreen({super.key});

  @override
  ConsumerState<WorkerDirectoryScreen> createState() =>
      _WorkerDirectoryScreenState();
}

class _WorkerDirectoryScreenState
    extends ConsumerState<WorkerDirectoryScreen> {
  static const int _pageSize = 20;

  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  String _search = '';
  bool? _active;
  int _page = 0;

  WorkerQuery get _query => (
  page: _page,
  size: _pageSize,
  search: _search,
  active: _active,
  sortBy: 'workerName',
  direction: 'ASC',
  );

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _searchChanged(String value) {
    _searchDebounce?.cancel();

    _searchDebounce = Timer(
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

  void _setStatus(bool? active) {
    if (_active == active) return;

    setState(() {
      _active = active;
      _page = 0;
    });
  }

  void _openCreate() {
    context.push('/workers/new');
  }

  void _openWorker(Worker worker) {
    context.push('/workers/${worker.id}');
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final workersAsync = ref.watch(workerPageProvider(query));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 600;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isCompact) ...[
              const AppSectionHeader(
                title: 'Workers',
                subtitle: 'Manage your workforce records and status.',
              ),
              const SizedBox(height: AppSpacing.x3),
              AppPrimaryButton(
                label: 'Create worker',
                icon: Icons.person_add_alt_1_rounded,
                onPressed: _openCreate,
                expand: true,
              ),
            ] else
              AppSectionHeader(
                title: 'Workers',
                subtitle: 'Manage your workforce records and status.',
                trailing: AppPrimaryButton(
                  label: 'Create worker',
                  icon: Icons.person_add_alt_1_rounded,
                  onPressed: _openCreate,
                ),
              ),
            const SizedBox(height: AppSpacing.x5),
            _WorkerFilters(
              searchController: _searchController,
              onSearchChanged: _searchChanged,
              active: _active,
              onStatusChanged: _setStatus,
              compact: isCompact,
            ),
            const SizedBox(height: AppSpacing.x5),
            workersAsync.when(
              loading: () => const SizedBox(
                height: 240,
                child: AppLoadingIndicator(
                  message: 'Loading workers...',
                ),
              ),
              error: (error, stackTrace) => SizedBox(
                height: 260,
                child: AppErrorState(
                  title: 'Workers could not be loaded',
                  message: _errorMessage(error),
                  onRetry: () {
                    ref.invalidate(workerPageProvider(query));
                  },
                ),
              ),
              data: (page) => _WorkerResults(
                page: page,
                compact: isCompact,
                onOpen: _openWorker,
                onPrevious: page.first
                    ? null
                    : () => setState(() => _page = page.page - 1),
                onNext: page.last
                    ? null
                    : () => setState(() => _page = page.page + 1),
                onClearFilters: _clearFilters,
                isFiltered: _search.isNotEmpty || _active != null,
                onCreate: _openCreate,
              ),
            ),
          ],
        );
      },
    );
  }

  void _clearFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();

    setState(() {
      _search = '';
      _active = null;
      _page = 0;
    });
  }

  String _errorMessage(Object error) => error is Exception
      ? error.toString()
      : 'Please check your connection and try again.';
}

class _WorkerFilters extends StatelessWidget {
  const _WorkerFilters({
    required this.searchController,
    required this.onSearchChanged,
    required this.active,
    required this.onStatusChanged,
    required this.compact,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final bool? active;
  final ValueChanged<bool?> onStatusChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final searchField = TextField(
      controller: searchController,
      onChanged: onSearchChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: 'Search workers',
        hintText: 'Search by worker name or employee code',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: searchController.text.isEmpty
            ? null
            : IconButton(
          tooltip: 'Clear search',
          onPressed: () {
            searchController.clear();
            onSearchChanged('');
          },
          icon: const Icon(Icons.close_rounded),
        ),
      ),
    );

    final filters = Wrap(
      spacing: AppSpacing.x2,
      runSpacing: AppSpacing.x2,
      children: [
        _WorkerStatusFilterChip(
          label: 'All',
          selected: active == null,
          onSelected: () => onStatusChanged(null),
        ),
        _WorkerStatusFilterChip(
          label: 'Active',
          selected: active == true,
          onSelected: () => onStatusChanged(true),
        ),
        _WorkerStatusFilterChip(
          label: 'Inactive',
          selected: active == false,
          onSelected: () => onStatusChanged(false),
        ),
      ],
    );

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: compact
          ? Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          searchField,
          const SizedBox(height: AppSpacing.x3),
          filters,
        ],
      )
          : Row(
        children: [
          Expanded(child: searchField),
          const SizedBox(width: AppSpacing.x4),
          filters,
        ],
      ),
    );
  }
}

class _WorkerResults extends StatelessWidget {
  const _WorkerResults({
    required this.page,
    required this.onOpen,
    required this.onPrevious,
    required this.onNext,
    required this.onClearFilters,
    required this.isFiltered,
    required this.onCreate,
    required this.compact,
  });

  final WorkerPage page;
  final ValueChanged<Worker> onOpen;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onClearFilters;
  final bool isFiltered;
  final VoidCallback onCreate;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (page.content.isEmpty) {
      return AppEmptyState(
        title: isFiltered ? 'No matching workers' : 'No workers yet',
        message: isFiltered
            ? 'Try another search or status filter.'
            : 'Create a worker to start managing your workforce.',
        icon: Icons.groups_outlined,
        action: isFiltered
            ? AppSecondaryButton(
          label: 'Clear filters',
          onPressed: onClearFilters,
        )
            : AppPrimaryButton(
          label: 'Create worker',
          icon: Icons.person_add_alt_1_rounded,
          onPressed: onCreate,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x1,
          ),
          child: Row(
            children: [
              Text(
                'Worker directory',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                '${page.totalElements} '
                    '${page.totalElements == 1 ? 'worker' : 'workers'}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.x3),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1100
                ? 3
                : constraints.maxWidth >= 680
                ? 2
                : 1;

            if (columns == 1) {
              return Column(
                children: [
                  for (var index = 0;
                  index < page.content.length;
                  index++) ...[
                    _WorkerListTile(
                      worker: page.content[index],
                      onTap: () => onOpen(page.content[index]),
                    ),
                    if (index != page.content.length - 1)
                      const SizedBox(height: AppSpacing.x3),
                  ],
                ],
              );
            }

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: page.content.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: AppSpacing.x3,
                mainAxisSpacing: AppSpacing.x3,
                mainAxisExtent: 150,
              ),
              itemBuilder: (context, index) {
                final worker = page.content[index];

                return _WorkerListTile(
                  worker: worker,
                  onTap: () => onOpen(worker),
                );
              },
            );
          },
        ),
        if (page.totalPages > 1) ...[
          const SizedBox(height: AppSpacing.x4),
          _WorkerPagination(
            currentPage: page.page + 1,
            totalPages: page.totalPages,
            onPrevious: onPrevious,
            onNext: onNext,
            compact: compact,
          ),
        ],
      ],
    );
  }
}

class _WorkerListTile extends StatelessWidget {
  const _WorkerListTile({
    required this.worker,
    required this.onTap,
  });

  final Worker worker;
  final VoidCallback onTap;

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

  String _labourOriginLabel(String? origin) {
    switch (origin?.toUpperCase()) {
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
    return AppContentCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: AppColors.primary,
              size: 25,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  worker.workerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Row(
                  children: [
                    const Icon(
                      Icons.badge_outlined,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.x1),
                    Flexible(
                      child: Text(
                        worker.employeeCode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x1),
                Wrap(
                  spacing: AppSpacing.x1,
                  runSpacing: AppSpacing.x1,
                  children: [
                    _WorkerInfoChip(
                      icon: Icons.person_outline_rounded,
                      label: _genderLabel(worker.gender),
                    ),
                    _WorkerInfoChip(
                      icon: Icons.location_on_outlined,
                      label: _labourOriginLabel(worker.labourOrigin),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  worker.mobileNumber?.isNotEmpty == true
                      ? worker.mobileNumber!
                      : 'No mobile number',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppStatusBadge(
                label: worker.active ? 'Active' : 'Inactive',
                tone: worker.active
                    ? AppStatusTone.success
                    : AppStatusTone.neutral,
              ),
              const SizedBox(height: AppSpacing.x1),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WorkerInfoChip extends StatelessWidget {
  const _WorkerInfoChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: AppColors.primary,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkerPagination extends StatelessWidget {
  const _WorkerPagination({
    required this.currentPage,
    required this.totalPages,
    required this.onPrevious,
    required this.onNext,
    required this.compact,
  });

  final int currentPage;
  final int totalPages;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text('Page $currentPage of $totalPages'),
          ),
          const SizedBox(height: AppSpacing.x2),
          Row(
            children: [
              Expanded(
                child: AppSecondaryButton(
                  label: 'Previous',
                  icon: Icons.chevron_left_rounded,
                  onPressed: onPrevious,
                  expand: true,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: AppSecondaryButton(
                  label: 'Next',
                  icon: Icons.chevron_right_rounded,
                  onPressed: onNext,
                  expand: true,
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AppSecondaryButton(
          label: 'Previous',
          icon: Icons.chevron_left_rounded,
          onPressed: onPrevious,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x4,
          ),
          child: Text('Page $currentPage of $totalPages'),
        ),
        AppSecondaryButton(
          label: 'Next',
          icon: Icons.chevron_right_rounded,
          onPressed: onNext,
        ),
      ],
    );
  }
}

class _WorkerStatusFilterChip extends StatelessWidget {
  const _WorkerStatusFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: selected,
    showCheckmark: false,
    selectedColor: AppColors.primarySoft,
    side: BorderSide(
      color: selected ? AppColors.primary : AppColors.outline,
    ),
    labelStyle: TextStyle(
      color: selected ? AppColors.primaryDark : AppColors.textMuted,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
    ),
    onSelected: (_) => onSelected(),
  );
}
