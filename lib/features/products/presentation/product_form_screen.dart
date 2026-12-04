import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_async_states.dart';
import '../../../shared/widgets/app_buttons.dart';
import '../../../shared/widgets/app_content_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../data/product_repository.dart';
import '../models/product.dart';
import '../providers/product_providers.dart';

class ProductFormScreen extends ConsumerWidget {
  const ProductFormScreen({super.key, this.productId});

  final int? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (productId == null) return const _ProductForm();

    return ref.watch(productDetailsProvider(productId!)).when(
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
          onRetry: () => ref.invalidate(productDetailsProvider(productId!)),
        ),
      ),
      data: (product) => _ProductForm(product: product),
    );
  }
}

class _ProductForm extends ConsumerStatefulWidget {
  const _ProductForm({this.product});

  final Product? product;

  @override
  ConsumerState<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<_ProductForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  late String _unitOfMeasurement;

  Map<String, String> _fieldErrors = const {};
  String? _submitError;
  bool _saving = false;

  bool get _editing => widget.product != null;

  static const Map<String, String> _units = {
    'TON': 'Ton',
    'KILOGRAM': 'Kilogram',
    'BAG': 'Bag',
    'PIECE': 'Piece',
  };

  @override
  void initState() {
    super.initState();

    _codeController = TextEditingController(
      text: widget.product?.productCode,
    );

    _nameController = TextEditingController(
      text: widget.product?.productName,
    );

    _descriptionController = TextEditingController(
      text: widget.product?.description,
    );

    _unitOfMeasurement =
        widget.product?.unitOfMeasurement ?? 'TON';
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: _editing ? 'Edit product' : 'Create product',
          subtitle: _editing
              ? 'Update the product information and unit of measurement.'
              : 'Add a new product to your product directory.',
        ),
        const SizedBox(height: AppSpacing.x4),

        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildIntroCard(),
                const SizedBox(height: AppSpacing.x4),

                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_submitError != null) ...[
                        _buildErrorBanner(),
                        const SizedBox(height: AppSpacing.x3),
                      ],
                      _buildProductInformationCard(),
                      const SizedBox(height: AppSpacing.x4),
                      _buildFormActions(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIntroCard() {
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
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 28,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _editing ? 'Product details' : 'Register a new product',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  _editing
                      ? 'Keep your product information accurate and up to date.'
                      : 'Enter the basic information to add this product to AmruthOps.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductInformationCard() {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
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
                      'Product information',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Enter the details below',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x2,
                  vertical: AppSpacing.x1,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Required *',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.x4),
          const Divider(color: AppColors.outline),
          const SizedBox(height: AppSpacing.x4),

          _buildFieldLabel('Product code', required: true),
          const SizedBox(height: AppSpacing.x2),
          TextFormField(
            controller: _codeController,
            decoration: InputDecoration(
              hintText: 'For example, PROD-001',
              prefixIcon: const Icon(Icons.tag_rounded),
              errorText: _fieldErrors['productCode'],
              helperText: 'Unique code used to identify this product.',
            ),
            textCapitalization: TextCapitalization.characters,
            maxLength: 30,
            validator: _validateCode,
            onChanged: (_) => _clearFieldError('productCode'),
          ),

          const SizedBox(height: AppSpacing.x3),

          _buildFieldLabel('Product name', required: true),
          const SizedBox(height: AppSpacing.x2),
          TextFormField(
            controller: _nameController,
            decoration: InputDecoration(
              hintText: 'Enter product name',
              prefixIcon: const Icon(Icons.inventory_2_outlined),
              errorText: _fieldErrors['productName'],
              helperText: 'Enter a clear and recognizable product name.',
            ),
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Enter a product name.';
              }

              if (value.length > 100) {
                return 'Product name must be 100 characters or fewer.';
              }

              return null;
            },
            onChanged: (_) => _clearFieldError('productName'),
          ),

          const SizedBox(height: AppSpacing.x3),

          _buildFieldLabel('Unit of measurement', required: true),
          const SizedBox(height: AppSpacing.x2),
          DropdownButtonFormField<String>(
            value: _unitOfMeasurement,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.straighten_rounded),
              errorText: _fieldErrors['unitOfMeasurement'],
              helperText: 'Select the unit used to measure this product.',
            ),
            items: _units.entries.map((entry) {
              return DropdownMenuItem<String>(
                value: entry.key,
                child: Text(entry.value),
              );
            }).toList(),
            onChanged: _saving
                ? null
                : (value) {
              if (value == null) return;

              setState(() {
                _unitOfMeasurement = value;
                _fieldErrors = {..._fieldErrors}
                  ..remove('unitOfMeasurement');
                _submitError = null;
              });
            },
            validator: (value) {
              if (value == null || !_units.containsKey(value)) {
                return 'Select a unit of measurement.';
              }
              return null;
            },
          ),

          const SizedBox(height: AppSpacing.x3),

          _buildFieldLabel('Description'),
          const SizedBox(height: AppSpacing.x2),
          TextFormField(
            controller: _descriptionController,
            decoration: InputDecoration(
              hintText: 'Describe this product or add useful notes...',
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 58),
                child: Icon(Icons.notes_rounded),
              ),
              alignLabelWithHint: true,
              errorText: _fieldErrors['description'],
              helperText: 'Optional. Maximum 1,000 characters.',
            ),
            minLines: 4,
            maxLines: 5,
            maxLength: 1000,
            validator: (value) => value != null && value.length > 1000
                ? 'Description must be 1,000 characters or fewer.'
                : null,
            onChanged: (_) => _clearFieldError('description'),
          ),

          const SizedBox(height: AppSpacing.x2),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 17,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Text(
                  'Fields marked with * are mandatory. '
                      'You can add or update the description later.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(
      String label, {
        bool required = false,
      }) {
    return Row(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        if (required)
          Text(
            ' *',
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.bold,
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

  Widget _buildFormActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 480;

        if (isMobile) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPrimaryButton(
                label: _editing ? 'Save changes' : 'Create product',
                icon: _editing ? Icons.save_outlined : Icons.add_rounded,
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: AppSpacing.x2),
              AppSecondaryButton(
                label: 'Cancel',
                onPressed: _saving ? null : () => context.pop(),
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
              label: _editing ? 'Save changes' : 'Create product',
              icon: _editing ? Icons.save_outlined : Icons.add_rounded,
              isLoading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ],
        );
      },
    );
  }

  String? _validateCode(String? value) {
    final code = value?.trim() ?? '';

    if (code.isEmpty) return 'Enter a product code.';

    if (code.length > 30 ||
        !RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,29}$').hasMatch(code)) {
      return 'Use 1–30 letters, numbers, dots, underscores, or hyphens.';
    }

    return null;
  }

  void _clearFieldError(String field) {
    if (!_fieldErrors.containsKey(field) && _submitError == null) return;

    setState(() {
      _fieldErrors = {..._fieldErrors}..remove(field);
      _submitError = null;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _submitError = null;
      _fieldErrors = const {};
    });

    final repository = ref.read(productRepositoryProvider);

    try {
      if (_editing) {
        await repository.update(
          id: widget.product!.id,
          productCode: _codeController.text,
          productName: _nameController.text,
          description: _descriptionController.text,
          unitOfMeasurement: _unitOfMeasurement,
        );

        ref.invalidate(productDetailsProvider(widget.product!.id));
      } else {
        await repository.create(
          productCode: _codeController.text,
          productName: _nameController.text,
          description: _descriptionController.text,
          unitOfMeasurement: _unitOfMeasurement,
        );
      }

      ref.invalidate(productPageProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _editing ? 'Product updated.' : 'Product created.',
          ),
        ),
      );

      if (_editing) {
        context.go('/super-admin/products/${widget.product!.id}');
      } else {
        context.go('/super-admin/products');
      }
    } on ProductRepositoryException catch (error) {
      if (!mounted) return;

      setState(() {
        _submitError = error.message;
        _fieldErrors = error.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _submitError = 'Unable to save the product. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}