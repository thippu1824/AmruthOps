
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
import '../models/product.dart';
import '../models/product_page.dart';
import '../providers/product_providers.dart';

class ProductDirectoryScreen extends ConsumerStatefulWidget {
  const ProductDirectoryScreen({super.key});

  @override
  ConsumerState<ProductDirectoryScreen> createState() =>
      _ProductDirectoryScreenState();
}

class _ProductDirectoryScreenState
    extends ConsumerState<ProductDirectoryScreen> {
  static const int _pageSize = 20;

  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  String _search = '';
  bool? _active;
  int _page = 0;

  ProductQuery get _query => (
  page: _page,
  size: _pageSize,
  search: _search,
  active: _active,
  sortBy: 'productName',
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
    context.push('/super-admin/products/new');
  }

  void _openProduct(Product product) {
    context.push('/super-admin/products/${product.id}');
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final productsAsync = ref.watch(productPageProvider(query));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 600;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isCompact) ...[
              const AppSectionHeader(
                title: 'Products',
                subtitle: 'Manage your product catalogue and status.',
              ),
              const SizedBox(height: AppSpacing.x3),
              AppPrimaryButton(
                label: 'Create product',
                icon: Icons.add_rounded,
                onPressed: _openCreate,
                expand: true,
              ),
            ] else
              AppSectionHeader(
                title: 'Products',
                subtitle: 'Manage your product catalogue and status.',
                trailing: AppPrimaryButton(
                  label: 'Create product',
                  icon: Icons.add_rounded,
                  onPressed: _openCreate,
                ),
              ),
            const SizedBox(height: AppSpacing.x5),
            _ProductFilters(
              searchController: _searchController,
              onSearchChanged: _searchChanged,
              active: _active,
              onStatusChanged: _setStatus,
              compact: isCompact,
            ),
            const SizedBox(height: AppSpacing.x5),
            productsAsync.when(
              loading: () => const SizedBox(
                height: 240,
                child: AppLoadingIndicator(
                  message: 'Loading products...',
                ),
              ),
              error: (error, stackTrace) => SizedBox(
                height: 260,
                child: AppErrorState(
                  title: 'Products could not be loaded',
                  message: _errorMessage(error),
                  onRetry: () {
                    ref.invalidate(productPageProvider(query));
                  },
                ),
              ),
              data: (page) => _ProductResults(
                page: page,
                compact: isCompact,
                onOpen: _openProduct,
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

class _ProductFilters extends StatelessWidget {
  const _ProductFilters({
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
        labelText: 'Search products',
        hintText: 'Search by product name or code',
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
        _ProductStatusFilterChip(
          label: 'All',
          selected: active == null,
          onSelected: () => onStatusChanged(null),
        ),
        _ProductStatusFilterChip(
          label: 'Active',
          selected: active == true,
          onSelected: () => onStatusChanged(true),
        ),
        _ProductStatusFilterChip(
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

class _ProductResults extends StatelessWidget {
  const _ProductResults({
    required this.page,
    required this.onOpen,
    required this.onPrevious,
    required this.onNext,
    required this.onClearFilters,
    required this.isFiltered,
    required this.onCreate,
    required this.compact,
  });

  final ProductPage page;
  final ValueChanged<Product> onOpen;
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
        title: isFiltered ? 'No matching products' : 'No products yet',
        message: isFiltered
            ? 'Try another search or status filter.'
            : 'Create a product to start building your catalogue.',
        icon: Icons.inventory_2_outlined,
        action: isFiltered
            ? AppSecondaryButton(
          label: 'Clear filters',
          onPressed: onClearFilters,
        )
            : AppPrimaryButton(
          label: 'Create product',
          icon: Icons.add_rounded,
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
                'Product directory',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                '${page.totalElements} '
                    '${page.totalElements == 1 ? 'product' : 'products'}',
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
                    _ProductListTile(
                      product: page.content[index],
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
                mainAxisExtent: 126,
              ),
              itemBuilder: (context, index) {
                final product = page.content[index];

                return _ProductListTile(
                  product: product,
                  onTap: () => onOpen(product),
                );
              },
            );
          },
        ),
        if (page.totalPages > 1) ...[
          const SizedBox(height: AppSpacing.x4),
          _ProductPagination(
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

class _ProductListTile extends StatelessWidget {
  const _ProductListTile({
    required this.product,
    required this.onTap,
  });

  final Product product;
  final VoidCallback onTap;

  String get _unitLabel {
    switch (product.unitOfMeasurement) {
      case 'TON':
        return 'Ton';
      case 'KILOGRAM':
        return 'Kilogram';
      case 'BAG':
        return 'Bag';
      case 'PIECE':
        return 'Piece';
      default:
        return product.unitOfMeasurement;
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
              Icons.inventory_2_outlined,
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
                  product.productName,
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
                      Icons.tag_rounded,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.x1),
                    Flexible(
                      child: Text(
                        product.productCode,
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
                Text(
                  'Unit: $_unitLabel',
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
                label: product.active ? 'Active' : 'Inactive',
                tone: product.active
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

class _ProductPagination extends StatelessWidget {
  const _ProductPagination({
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

class _ProductStatusFilterChip extends StatelessWidget {
  const _ProductStatusFilterChip({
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
