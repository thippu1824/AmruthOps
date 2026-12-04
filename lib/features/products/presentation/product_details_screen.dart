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
import '../data/product_repository.dart';
import '../models/product.dart';
import '../providers/product_providers.dart';

class ProductDetailsScreen extends ConsumerWidget {
  const ProductDetailsScreen({super.key, required this.productId});

  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(productDetailsProvider(productId));

    return productAsync.when(
      loading: () => const SizedBox(
        height: 320,
        child: AppLoadingIndicator(message: 'Loading product...'),
      ),
      error: (error, stackTrace) => SizedBox(
        height: 320,
        child: AppErrorState(
          title: 'Product could not be loaded',
          message: error is Exception
              ? error.toString()
              : 'Please check your connection and try again.',
          onRetry: () => ref.invalidate(productDetailsProvider(productId)),
        ),
      ),
      data: (product) => _ProductDetails(
        product: product,
        onEdit: () => context.push('/super-admin/products/$productId/edit'),
        onStatusChanged: (active) async {
          await _changeStatus(context, ref, product, active);
        },
      ),
    );
  }

  Future<void> _changeStatus(
      BuildContext context,
      WidgetRef ref,
      Product product,
      bool active,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(active ? 'Activate product?' : 'Deactivate product?'),
        content: Text(
          active
              ? '${product.productName} will be marked active.'
              : '${product.productName} will be marked inactive. Existing records will remain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(active ? 'Activate' : 'Deactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref
          .read(productRepositoryProvider)
          .updateStatus(id: product.id, active: active);

      ref.invalidate(productDetailsProvider(product.id));
      ref.invalidate(productPageProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            active ? 'Product activated.' : 'Product deactivated.',
          ),
        ),
      );
    } on ProductRepositoryException catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update product status.')),
      );
    }
  }
}

class _ProductDetails extends StatelessWidget {
  const _ProductDetails({
    required this.product,
    required this.onEdit,
    required this.onStatusChanged,
  });

  final Product product;
  final VoidCallback onEdit;
  final ValueChanged<bool> onStatusChanged;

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
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionHeader(
                  title: 'Product details',
                  subtitle: 'View and manage product information.',
                  trailing: AppStatusBadge(
                    label: product.active ? 'Active' : 'Inactive',
                    tone: product.active
                        ? AppStatusTone.success
                        : AppStatusTone.neutral,
                  ),
                ),

                const SizedBox(height: AppSpacing.x4),

                _ProductHeroCard(
                  product: product,
                  unitLabel: _unitLabel,
                ),

                const SizedBox(height: AppSpacing.x5),

                _sectionTitle(
                  icon: Icons.info_outline_rounded,
                  title: 'Product information',
                  subtitle: 'Basic information and identification.',
                ),

                const SizedBox(height: AppSpacing.x3),

                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _ProductInfoCard(
                          icon: Icons.qr_code_rounded,
                          label: 'Product code',
                          value: product.productCode,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                      Expanded(
                        child: _ProductInfoCard(
                          icon: Icons.straighten_rounded,
                          label: 'Unit of measurement',
                          value: _unitLabel,
                        ),
                      ),
                    ],
                  )
                else
                  Column(
                    children: [
                      _ProductInfoCard(
                        icon: Icons.qr_code_rounded,
                        label: 'Product code',
                        value: product.productCode,
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      _ProductInfoCard(
                        icon: Icons.straighten_rounded,
                        label: 'Unit of measurement',
                        value: _unitLabel,
                      ),
                    ],
                  ),

                const SizedBox(height: AppSpacing.x3),

                _ProductInfoCard(
                  icon: Icons.notes_rounded,
                  label: 'Description',
                  value: product.description?.isNotEmpty == true
                      ? product.description!
                      : 'No description provided',
                  multiline: true,
                ),

                const SizedBox(height: AppSpacing.x3),

                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _ProductInfoCard(
                          icon: Icons.calendar_today_outlined,
                          label: 'Created on',
                          value: MaterialLocalizations.of(context)
                              .formatMediumDate(product.createdAt.toLocal()),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                      Expanded(
                        child: _ProductInfoCard(
                          icon: Icons.update_rounded,
                          label: 'Last updated',
                          value: MaterialLocalizations.of(context)
                              .formatMediumDate(product.updatedAt.toLocal()),
                        ),
                      ),
                    ],
                  )
                else
                  Column(
                    children: [
                      _ProductInfoCard(
                        icon: Icons.calendar_today_outlined,
                        label: 'Created on',
                        value: MaterialLocalizations.of(context)
                            .formatMediumDate(product.createdAt.toLocal()),
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      _ProductInfoCard(
                        icon: Icons.update_rounded,
                        label: 'Last updated',
                        value: MaterialLocalizations.of(context)
                            .formatMediumDate(product.updatedAt.toLocal()),
                      ),
                    ],
                  ),

                const SizedBox(height: AppSpacing.x5),

                _sectionTitle(
                  icon: Icons.settings_outlined,
                  title: 'Product actions',
                  subtitle: 'Manage this product.',
                ),

                const SizedBox(height: AppSpacing.x3),

                AppContentCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppPrimaryButton(
                        label: 'Edit product details',
                        icon: Icons.edit_outlined,
                        onPressed: onEdit,
                        expand: true,
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      AppSecondaryButton(
                        label: product.active
                            ? 'Deactivate product'
                            : 'Activate product',
                        icon: product.active
                            ? Icons.pause_circle_outline
                            : Icons.check_circle_outline,
                        onPressed: () => onStatusChanged(!product.active),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.x3),

                _buildStatusNote(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle({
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
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: AppSpacing.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusNote() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: AppColors.info.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.info.withOpacity(0.18)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.info, size: 19),
          SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Text(
              'Product status does not remove existing records. '
                  'Deactivated products remain available in historical records.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductHeroCard extends StatelessWidget {
  const _ProductHeroCard({
    required this.product,
    required this.unitLabel,
  });

  final Product product;
  final String unitLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.forest, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 34,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: AppSpacing.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.productName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'Product ID  #${product.id}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x2,
                    vertical: AppSpacing.x1,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${product.active ? 'ACTIVE' : 'INACTIVE'} PRODUCT  •  $unitLabel',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductInfoCard extends StatelessWidget {
  const _ProductInfoCard({
    required this.icon,
    required this.label,
    required this.value,
    this.multiline = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.x2),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 21),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}