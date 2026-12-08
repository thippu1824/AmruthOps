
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
import '../models/app_user.dart';
import '../models/user_page.dart';
import '../models/user_roles.dart';
import '../providers/user_providers.dart';

class UserDirectoryScreen extends ConsumerStatefulWidget {
  const UserDirectoryScreen({super.key});

  @override
  ConsumerState<UserDirectoryScreen> createState() =>
      _UserDirectoryScreenState();
}

class _UserDirectoryScreenState extends ConsumerState<UserDirectoryScreen> {
  static const _pageSize = 20;

  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  String _search = '';
  String? _role;
  bool? _active;
  int _page = 0;

  UserQuery get _query => (
  page: _page,
  size: _pageSize,
  search: _search,
  role: _role,
  active: _active,
  sortBy: 'username',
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

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final usersAsync = ref.watch(
      userPageProvider((
      query: query,
      plantId: null,
      )),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionHeader(
          title: 'Users',
          subtitle: 'Create accounts and manage access for your team.',
        ),

        const SizedBox(height: AppSpacing.x4),

        // Responsive Create User button.
        LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 600;

            return Align(
              alignment:
              isMobile ? Alignment.center : Alignment.centerRight,
              child: SizedBox(
                width: isMobile ? double.infinity : null,
                child: AppPrimaryButton(
                  label: 'Create user',
                  icon: Icons.person_add_alt_1_rounded,
                  onPressed: () =>
                      context.push('/super-admin/users/new'),
                ),
              ),
            );
          },
        ),

        const SizedBox(height: AppSpacing.x4),

        // Search and filters.
        AppContentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _searchController,
                onChanged: _searchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Search users',
                  hintText: 'Search username or display name',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _clearFilters,
                  )
                      : null,
                ),
              ),

              const SizedBox(height: AppSpacing.x3),

              LayoutBuilder(
                builder: (context, constraints) {
                  final isMobile = constraints.maxWidth < 600;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: isMobile ? double.infinity : 240,
                        child: DropdownButtonFormField<String>(
                          initialValue: _role ?? '',
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Filter by role',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('All roles'),
                            ),
                            for (final role in supportedUserRoles)
                              DropdownMenuItem(
                                value: role,
                                child: Text(userRoleLabel(role)),
                              ),
                          ],
                          onChanged: (value) => setState(() {
                            _role = value == null || value.isEmpty
                                ? null
                                : value;
                            _page = 0;
                          }),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.x3),

                      Wrap(
                        spacing: AppSpacing.x2,
                        runSpacing: AppSpacing.x2,
                        children: [
                          FilterChip(
                            avatar: const Icon(
                              Icons.people_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('All statuses'),
                            selected: _active == null,
                            onSelected: (_) => setState(() {
                              _active = null;
                              _page = 0;
                            }),
                          ),
                          FilterChip(
                            avatar: const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Active'),
                            selected: _active == true,
                            onSelected: (_) => setState(() {
                              _active = true;
                              _page = 0;
                            }),
                          ),
                          FilterChip(
                            avatar: const Icon(
                              Icons.cancel_outlined,
                              size: 18,
                            ),
                            label: const Text('Inactive'),
                            selected: _active == false,
                            onSelected: (_) => setState(() {
                              _active = false;
                              _page = 0;
                            }),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.x4),

        usersAsync.when(
          loading: () => const SizedBox(
            height: 240,
            child: AppLoadingIndicator(message: 'Loading users...'),
          ),
          error: (error, stackTrace) => SizedBox(
            height: 260,
            child: AppErrorState(
              title: 'Users could not be loaded',
              message: error is Exception
                  ? error.toString()
                  : 'Please check your connection and try again.',
              onRetry: () => ref.invalidate(
                userPageProvider((
                query: query,
                plantId: null,
                )),
              ),
            ),
          ),
          data: (page) => _UserResults(
            page: page,
            onOpen: (user) =>
                context.push('/super-admin/users/${user.id}'),
            onPrevious: page.first
                ? null
                : () => setState(() => _page = page.page - 1),
            onNext: page.last
                ? null
                : () => setState(() => _page = page.page + 1),
            isFiltered:
            _search.isNotEmpty || _role != null || _active != null,
            onClearFilters: _clearFilters,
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
      _role = null;
      _active = null;
      _page = 0;
    });
  }
}

class _UserResults extends StatelessWidget {
  const _UserResults({
    required this.page,
    required this.onOpen,
    required this.onPrevious,
    required this.onNext,
    required this.isFiltered,
    required this.onClearFilters,
  });

  final UserPage page;
  final ValueChanged<AppUser> onOpen;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final bool isFiltered;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    if (page.content.isEmpty) {
      return AppEmptyState(
        title: isFiltered ? 'No matching users' : 'No users yet',
        message: isFiltered
            ? 'Try another search or filter.'
            : 'Create a user to grant access to AmruthOps.',
        icon: Icons.people_outline_rounded,
        action: isFiltered
            ? AppSecondaryButton(
          label: 'Clear filters',
          onPressed: onClearFilters,
        )
            : null,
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
              const Icon(
                Icons.people_alt_outlined,
                size: 18,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: AppSpacing.x2),
              Text(
                '${page.totalElements} '
                    '${page.totalElements == 1 ? 'user' : 'users'}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.x3),

        for (final user in page.content) ...[
          _UserTile(
            user: user,
            onTap: () => onOpen(user),
          ),
          const SizedBox(height: AppSpacing.x3),
        ],

        if (page.totalPages > 1) ...[
          const SizedBox(height: AppSpacing.x2),
          LayoutBuilder(
            builder: (context, constraints) {
              return Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.x2,
                runSpacing: AppSpacing.x3,
                children: [
                  AppSecondaryButton(
                    label: 'Previous',
                    icon: Icons.chevron_left_rounded,
                    onPressed: onPrevious,
                  ),
                  Text(
                    'Page ${page.page + 1} of ${page.totalPages}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  AppSecondaryButton(
                    label: 'Next',
                    icon: Icons.chevron_right_rounded,
                    onPressed: onNext,
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.onTap,
  });

  final AppUser user;
  final VoidCallback onTap;

  String _formatGender(String? gender) {
    switch (gender?.toUpperCase()) {
      case 'MALE':
        return 'Male';
      case 'FEMALE':
        return 'Female';
      case 'OTHER':
        return 'Other';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileDetails = <Widget>[];

    void addDetail(IconData icon, String? value) {
      if (value == null || value.trim().isEmpty) return;

      profileDetails.add(
        _UserMeta(
          icon: icon,
          value: value.trim(),
        ),
      );
    }

    addDetail(Icons.badge_outlined, user.employeeCode);
    addDetail(Icons.phone_outlined, user.phoneNumber);
    addDetail(Icons.email_outlined, user.email);
    addDetail(
      Icons.person_outline_rounded,
      _formatGender(user.gender),
    );

    return AppContentCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: AppColors.primarySoft,
                foregroundColor: AppColors.primary,
                child: Text(
                  user.displayName.trim().isEmpty
                      ? 'U'
                      : user.displayName.trim()[0].toUpperCase(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              const SizedBox(width: AppSpacing.x3),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      '@${user.username}',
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

              AppStatusBadge(
                label: user.active ? 'Active' : 'Inactive',
                tone: user.active
                    ? AppStatusTone.success
                    : AppStatusTone.neutral,
              ),
            ],
          ),

          if (profileDetails.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.x3),
            const Divider(
              height: 1,
              color: AppColors.outline,
            ),
            const SizedBox(height: AppSpacing.x3),
            Wrap(
              spacing: AppSpacing.x4,
              runSpacing: AppSpacing.x3,
              children: profileDetails,
            ),
          ],

          if (user.roles.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.x3),
            if (profileDetails.isEmpty)
              const Divider(
                height: 1,
                color: AppColors.outline,
              ),
            if (profileDetails.isEmpty)
              const SizedBox(height: AppSpacing.x3),
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: [
                for (final role in user.roles)
                  AppStatusBadge(
                    label: userRoleLabel(role),
                    tone: AppStatusTone.info,
                  ),
              ],
            ),
          ],

          const SizedBox(height: AppSpacing.x2),

          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View details',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: AppSpacing.x1),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UserMeta extends StatelessWidget {
  const _UserMeta({
    required this.icon,
    required this.value,
  });

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
