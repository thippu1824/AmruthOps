import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

class AmruthOpsHeader extends StatelessWidget implements PreferredSizeWidget {
  const AmruthOpsHeader({
    super.key,
    required this.username,
    required this.roleLabel,
    required this.onLogout,
  });

  final String username;
  final String roleLabel;
  final VoidCallback onLogout;

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    final showFullProfile = MediaQuery.of(context).size.width >= 480;

    return AppBar(
      toolbarHeight: preferredSize.height,
      titleSpacing: AppSpacing.x2,
      title: Row(
        children: [
          Image.asset(
            'assets/images/amruth_logo.png',
            width: 36,
            height: 36,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: AppSpacing.x2),
          Flexible(
            child: Text(
              'AmruthOps',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.forest,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (showFullProfile)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.x2),
            child: _ProfileSummary(username: username, roleLabel: roleLabel),
          )
        else
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.x1),
            child: Tooltip(
              message: '$username - $roleLabel',
              child: CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primarySoft,
                foregroundColor: AppColors.primary,
                child: Text(_initial(username)),
              ),
            ),
          ),
        IconButton(
          tooltip: 'Sign out',
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded),
          color: AppColors.forest,
        ),
        const SizedBox(width: AppSpacing.x1),
      ],
    );
  }

  static String _initial(String username) =>
      username.trim().isEmpty ? 'U' : username.trim()[0].toUpperCase();
}

class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary({required this.username, required this.roleLabel});

  final String username;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 190),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.primarySoft,
            foregroundColor: AppColors.primary,
            child: Text(AmruthOpsHeader._initial(username)),
          ),
          const SizedBox(width: AppSpacing.x2),
          Flexible(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  roleLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
