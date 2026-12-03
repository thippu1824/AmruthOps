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
import '../models/plant.dart';
import '../models/plant_page.dart';
import '../providers/plant_providers.dart';

class PlantDirectoryScreen extends ConsumerStatefulWidget {
  const PlantDirectoryScreen({super.key});

  @override
  ConsumerState<PlantDirectoryScreen> createState() =>
      _PlantDirectoryScreenState();
}

class _PlantDirectoryScreenState extends ConsumerState<PlantDirectoryScreen> {
  static const int _pageSize = 20;

  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _search = '';
  bool? _active;
  int _page = 0;

  PlantQuery get _query => (
    page: _page,
    size: _pageSize,
    search: _search,
    active: _active,
    sortBy: 'plantName',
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
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _search = value.trim();
        _page = 0;
      });
    });
  }

  void _setStatus(bool? active) {
    if (_active == active) return;
    setState(() {
      _active = active;
      _page = 0;
    });
  }

  void _openCreate() => context.push('/super-admin/plants/new');

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final plantsAsync = ref.watch(plantPageProvider(query));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionHeader(
          title: 'Plants',
          subtitle: 'Create and maintain your plant directory.',
        ),
        const SizedBox(height: AppSpacing.x4),
        Align(
          alignment: Alignment.centerRight,
          child: AppPrimaryButton(
            label: 'Create plant',
            icon: Icons.add_rounded,
            onPressed: _openCreate,
          ),
        ),
        const SizedBox(height: AppSpacing.x4),
        AppContentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _searchController,
                onChanged: _searchChanged,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: 'Search plants',
                  hintText: 'Search by plant name or code',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              Wrap(
                spacing: AppSpacing.x2,
                children: [
                  _StatusFilterChip(
                    label: 'All',
                    selected: _active == null,
                    onSelected: () => _setStatus(null),
                  ),
                  _StatusFilterChip(
                    label: 'Active',
                    selected: _active == true,
                    onSelected: () => _setStatus(true),
                  ),
                  _StatusFilterChip(
                    label: 'Inactive',
                    selected: _active == false,
                    onSelected: () => _setStatus(false),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.x4),
        plantsAsync.when(
          loading: () => const SizedBox(
            height: 240,
            child: AppLoadingIndicator(message: 'Loading plants...'),
          ),
          error: (error, stackTrace) => SizedBox(
            height: 260,
            child: AppErrorState(
              title: 'Plants could not be loaded',
              message: _errorMessage(error),
              onRetry: () => ref.invalidate(plantPageProvider(query)),
            ),
          ),
          data: (page) => _PlantResults(
            page: page,
            onOpen: (plant) => context.push('/super-admin/plants/${plant.id}'),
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

class _PlantResults extends StatelessWidget {
  const _PlantResults({
    required this.page,
    required this.onOpen,
    required this.onPrevious,
    required this.onNext,
    required this.onClearFilters,
    required this.isFiltered,
    required this.onCreate,
  });

  final PlantPage page;
  final ValueChanged<Plant> onOpen;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onClearFilters;
  final bool isFiltered;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    if (page.content.isEmpty) {
      return AppEmptyState(
        title: isFiltered ? 'No matching plants' : 'No plants yet',
        message: isFiltered
            ? 'Try another search or status filter.'
            : 'Create a plant to start building the directory.',
        icon: Icons.factory_outlined,
        action: isFiltered
            ? AppSecondaryButton(
                label: 'Clear filters',
                onPressed: onClearFilters,
              )
            : AppPrimaryButton(
                label: 'Create plant',
                icon: Icons.add_rounded,
                onPressed: onCreate,
              ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x1),
          child: Text(
            '${page.totalElements} ${page.totalElements == 1 ? 'plant' : 'plants'}',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: AppColors.textMuted),
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        for (final plant in page.content) ...[
          _PlantListTile(plant: plant, onTap: () => onOpen(plant)),
          const SizedBox(height: AppSpacing.x3),
        ],
        if (page.totalPages > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppSecondaryButton(
                label: 'Previous',
                icon: Icons.chevron_left_rounded,
                onPressed: onPrevious,
              ),
              Text('Page ${page.page + 1} of ${page.totalPages}'),
              AppSecondaryButton(
                label: 'Next',
                icon: Icons.chevron_right_rounded,
                onPressed: onNext,
              ),
            ],
          ),
      ],
    );
  }
}

class _PlantListTile extends StatelessWidget {
  const _PlantListTile({required this.plant, required this.onTap});

  final Plant plant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.factory_outlined, color: AppColors.primary),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plant.plantName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  plant.plantCode,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          AppStatusBadge(
            label: plant.active ? 'Active' : 'Inactive',
            tone: plant.active ? AppStatusTone.success : AppStatusTone.neutral,
          ),
          const SizedBox(width: AppSpacing.x1),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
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
    onSelected: (_) => onSelected(),
  );
}
