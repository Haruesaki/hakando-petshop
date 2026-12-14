import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/admin_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_products_view_model.dart';
import '../widgets/admin_bottom_nav.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A02 - Kelola Produk Admin Hakando.
class AdminProductsView extends StatefulWidget {
  const AdminProductsView({super.key, this.viewModel});

  final AdminProductsViewModel? viewModel;

  @override
  State<AdminProductsView> createState() => _AdminProductsViewState();
}

class _AdminProductsViewState extends State<AdminProductsView> {
  late final AdminProductsViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminProductsViewModel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _viewModel.refreshData(force: false);
    });
  }

  @override
  void dispose() {
    if (_ownsViewModel) _viewModel.dispose();
    super.dispose();
  }

  Future<void> _showAdjustStockDialog(AdminProduct product) async {
    final rawStock = await showDialog<String>(
      context: context,
      builder: (_) => _AdjustStockDialog(product: product),
    );

    if (rawStock == null) return;
    final parsed = int.tryParse(rawStock.trim());
    if (parsed != null && parsed >= 0) {
      final ok = await _viewModel.updateStock(product.id, parsed);
      if (mounted) {
        showAdminSnackBar(
          context,
          ok
              ? 'Stok ${product.name} diperbarui.'
              : (_viewModel.lastError ?? 'Gagal memperbarui stok.'),
        );
      }
    }
  }

  Future<void> _confirmDelete(AdminProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        title: Text('Hapus Produk?', style: AppTypography.title),
        content: Text(
          'Produk "${product.name}" akan dihapus dari etalase toko.',
          style: AppTypography.bodyMd,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Batal',
              style: AppTypography.label.copyWith(color: AppColors.mutedText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Hapus',
              style: AppTypography.label.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final ok = await _viewModel.deleteProduct(product.id);
      if (mounted) {
        showAdminSnackBar(
          context,
          ok
              ? '${product.name} berhasil dihapus.'
              : (_viewModel.lastError ?? 'Gagal menghapus produk.'),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final products = _viewModel.filteredProducts;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.screenTop,
                      AppSpacing.screenHorizontal,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Produk',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.h1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            AdminHeaderAddButton(
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.adminProductForm),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AdminSearchField(
                          hintText: 'Cari nama atau SKU produk...',
                          onChanged: _viewModel.setSearchQuery,
                        ),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenHorizontal,
                      ),
                      children: [
                        AdminFilterPill(
                          label: 'Semua (${_viewModel.totalCount})',
                          isSelected: _viewModel.selectedFilter ==
                              AdminProductFilter.semua,
                          onTap: () =>
                              _viewModel.setFilter(AdminProductFilter.semua),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Aktif',
                          isSelected: _viewModel.selectedFilter ==
                              AdminProductFilter.aktif,
                          onTap: () =>
                              _viewModel.setFilter(AdminProductFilter.aktif),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Stok Tipis (${_viewModel.lowStockCount})',
                          isSelected: _viewModel.selectedFilter ==
                              AdminProductFilter.stokTipis,
                          onTap: () => _viewModel
                              .setFilter(AdminProductFilter.stokTipis),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Nonaktif',
                          isSelected: _viewModel.selectedFilter ==
                              AdminProductFilter.nonaktif,
                          onTap: () =>
                              _viewModel.setFilter(AdminProductFilter.nonaktif),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_viewModel.isSyncing)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        0,
                        AppSpacing.screenHorizontal,
                        10,
                      ),
                      child: LinearProgressIndicator(
                        minHeight: 2.5,
                        semanticsLabel: 'Menyinkronkan produk',
                        color: AppColors.primaryCta,
                        backgroundColor: AppColors.secondaryTint,
                      ),
                    ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primaryCta,
                      onRefresh: _viewModel.refreshData,
                      child: products.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height: 220,
                                  child: Center(
                                    child: Text(
                                      'Produk tidak ditemukan.',
                                      style: AppTypography.bodyMd.copyWith(
                                        color: AppColors.mutedText,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screenHorizontal,
                                2,
                                AppSpacing.screenHorizontal,
                                AppSpacing.lg,
                              ),
                              itemCount: products.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                final item = products[index];
                                return _AdminProductCard(
                                  product: item,
                                  onEdit: () => Navigator.of(context).pushNamed(
                                    AppRoutes.adminProductForm,
                                    arguments:
                                        AdminProductFormArguments(product: item),
                                  ),
                                  onAdjustStock: () =>
                                      _showAdjustStockDialog(item),
                                  onDelete: () => _confirmDelete(item),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: const AdminBottomNav(currentIndex: 1),
          );
        },
      ),
    );
  }
}

class _AdminProductCard extends StatelessWidget {
  const _AdminProductCard({
    required this.product,
    required this.onEdit,
    required this.onAdjustStock,
    required this.onDelete,
  });

  final AdminProduct product;
  final VoidCallback onEdit;
  final VoidCallback onAdjustStock;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg) = switch (product.status) {
      AdminProductStatus.aktif => (AppColors.successTint, AppColors.successDark),
      AdminProductStatus.stokTipis =>
        (AppColors.dangerTint, AppColors.dangerDark),
      AdminProductStatus.nonaktif =>
        (AdminPillBadge.neutralBg, AppColors.mutedText),
    };

    return AdminSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 62,
                height: 62,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppColors.secondaryTint,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: (product.imageUrl != null &&
                        product.imageUrl!.trim().isNotEmpty)
                    ? HakandoNetworkImage(
                        imageUrl: product.imageUrl,
                        fallbackAsset: 'assets/icons/ic_product_placeholder.svg',
                        width: 62,
                        height: 62,
                        fit: BoxFit.cover,
                        fallbackPadding: const EdgeInsets.all(14),
                        fallbackColorFilter: const ColorFilter.mode(
                          AppColors.primaryCta,
                          BlendMode.srcIn,
                        ),
                      )
                    : const Icon(
                        Icons.pets_rounded,
                        color: AppColors.primaryCta,
                        size: 24,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title.copyWith(
                              fontSize: 15.5,
                              height: 1.25,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AdminPillBadge(
                          label: product.status.label,
                          backgroundColor: badgeBg,
                          foregroundColor: badgeFg,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${product.categoryName} • SKU: ${product.sku}',
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColors.mutedText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      children: [
                        Text(
                          product.formattedPrice,
                          style: AppTypography.title.copyWith(
                            fontSize: 15.5,
                            color: AppColors.primaryCta,
                          ),
                        ),
                        Text(
                          'Stok: ${product.stock} • ${product.formattedWeight}',
                          style: AppTypography.captionSmall.copyWith(
                            color: AppColors.mutedText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.divider),
          ),
          Row(
            children: [
              Expanded(
                child: HakandoTapScale(
                  pressedScale: 0.97,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
                  onTap: onEdit,
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm + 2),
                      border: Border.all(color: AppColors.warmBorder),
                    ),
                    child: Text(
                      'Ubah Produk',
                      style: AppTypography.label.copyWith(
                        color: AppColors.primaryCta,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: HakandoTapScale(
                  pressedScale: 0.97,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
                  onTap: onAdjustStock,
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryTint,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm + 2),
                    ),
                    child: Text(
                      'Atur Stok',
                      style: AppTypography.label.copyWith(
                        color: AppColors.primaryCta,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              HakandoTapScale(
                pressedScale: 0.94,
                semanticLabel: 'Hapus ${product.name}',
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
                onTap: onDelete,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.dangerTint,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusSm + 2),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: AppColors.dangerDark,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdjustStockDialog extends StatefulWidget {
  const _AdjustStockDialog({required this.product});

  final AdminProduct product;

  @override
  State<_AdjustStockDialog> createState() => _AdjustStockDialogState();
}

class _AdjustStockDialogState extends State<_AdjustStockDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: '${widget.product.stock}');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      title: Text('Atur Stok Produk', style: AppTypography.title),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.product.name, style: AppTypography.bodySemiBold),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Stok Tersedia',
                  filled: true,
                  fillColor: AppColors.canvas,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Batal',
            style: AppTypography.label.copyWith(color: AppColors.mutedText),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(
            'Simpan',
            style: AppTypography.label.copyWith(
              color: AppColors.primaryCta,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}