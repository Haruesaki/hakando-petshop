import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_back_app_bar.dart';
import '../../../core/widgets/hakando_filter_chip.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_tab_app_bar.dart';
import '../../profile/widgets/profile_decor_background.dart';
import '../view_models/category_detail_view_model.dart';
import '../widgets/catalog_product_grid.dart';

/// Layar 14 - Detail Kategori untuk menelusuri produk berdasarkan kategori & sub-kategori.
class CategoryDetailView extends StatefulWidget {
  const CategoryDetailView({
    super.key,
    required this.categoryId,
    this.viewModel,
  });

  final String categoryId;
  final CategoryDetailViewModel? viewModel;

  @override
  State<CategoryDetailView> createState() => _CategoryDetailViewState();
}

class _CategoryDetailViewState extends State<CategoryDetailView> {
  late final CategoryDetailViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        CategoryDetailViewModel(categoryId: widget.categoryId);
    unawaited(_viewModel.initialize());
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _openSortSheet() async {
    final chosen = await showCatalogSortSheet(
      context,
      currentOption: _viewModel.sortOption,
    );
    if (chosen != null) {
      _viewModel.selectSort(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final category = _viewModel.category;
          final products = _viewModel.products;
          final displayCount =
              category.productCount > 0 ? category.productCount : products.length;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: Stack(
              children: [
                const ProfileDecorBackground(),
                SafeArea(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.axis == Axis.vertical &&
                          notification.metrics.pixels >=
                              notification.metrics.maxScrollExtent - 200 &&
                          _viewModel.hasMore &&
                          !_viewModel.isLoadingMore) {
                        unawaited(_viewModel.loadMore());
                      }
                      return false;
                    },
                    child: RefreshIndicator(
                      color: AppColors.primaryCta,
                      onRefresh: () =>
                          _viewModel.initialize(forceRefresh: true),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenHorizontal,
                          AppSpacing.sm,
                          AppSpacing.screenHorizontal,
                          AppSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_viewModel.isLoading)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 8),
                                child: LinearProgressIndicator(
                                  minHeight: 2.5,
                                  semanticsLabel: 'Memuat katalog kategori',
                                  color: AppColors.primaryCta,
                                  backgroundColor: AppColors.secondaryTint,
                                ),
                              ),
                            HakandoBackAppBar(
                              title: 'Kategori: ${category.name}',
                              actions: [
                                HakandoCircleActionButton(
                                  iconAsset: 'assets/icons/ic_search.svg',
                                  tooltip: 'Cari produk',
                                  semanticLabel: 'Cari produk',
                                  onTap: () => Navigator.of(context).pushNamed(
                                    AppRoutes.search,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                HakandoCircleActionButton(
                                  iconAsset: 'assets/icons/ic_cart.svg',
                                  tooltip: 'Keranjang',
                                  semanticLabel: _viewModel.cartCount > 0
                                      ? 'Keranjang, ${_viewModel.cartCount} barang'
                                      : 'Keranjang',
                                  badgeCount: _viewModel.cartCount,
                                  onTap: () => Navigator.of(context).pushNamed(
                                    AppRoutes.cart,
                                  ),
                                ),
                              ],
                            ),
                            if (_viewModel.errorMessage != null) ...[
                              const SizedBox(height: 10),
                              CatalogErrorBanner(
                                message: _viewModel.errorMessage!,
                                onRetryTap: () =>
                                    _viewModel.initialize(forceRefresh: true),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryTint,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusLg),
                                border: Border.all(color: AppColors.warmBorder),
                              ),
                              child: Row(
                                children: [
                                  ExcludeSemantics(
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusMd,
                                        ),
                                        border: Border.all(
                                          color: AppColors.warmBorder,
                                        ),
                                      ),
                                      child: Center(
                                        child: HakandoNetworkImage(
                                          imageUrl: category.imageUrl,
                                          fallbackAsset: category.iconAsset,
                                          width: 24,
                                          height: 24,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          category.headline,
                                          maxLines: isLargeText ? 2 : 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.title.copyWith(
                                            color: AppColors.primaryDark,
                                          ),
                                        ),
                                        Text(
                                          category.subtitle,
                                          maxLines: isLargeText ? 2 : 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.mutedText,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        if (isLargeText) ...[
                                          const SizedBox(height: AppSpacing.xs),
                                          _CategoryCountPill(
                                            count: displayCount,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (!isLargeText) ...[
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      flex: 0,
                                      child: _CategoryCountPill(
                                        count: displayCount,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (int i = 0;
                                      i < _viewModel.subCategories.length;
                                      i++) ...[
                                    HakandoFilterChip(
                                      label: _viewModel.subCategories[i],
                                      isSelected:
                                          _viewModel.selectedSubCategory ==
                                              _viewModel.subCategories[i],
                                      onTap: () => _viewModel.selectSubCategory(
                                        _viewModel.subCategories[i],
                                      ),
                                    ),
                                    if (i < _viewModel.subCategories.length - 1)
                                      const SizedBox(width: AppSpacing.sm),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            CatalogMetaSortRow(
                              productCount: products.length,
                              sortOption: _viewModel.sortOption,
                              onSortTap: _openSortSheet,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            CatalogProductGrid(
                              products: products,
                              onProductTap: (product) =>
                                  Navigator.of(context).pushNamed(
                                AppRoutes.productDetail,
                                arguments: ProductDetailRouteArguments(
                                  product: product,
                                ),
                              ),
                            ),
                            CatalogPaginationFooter(
                              hasMore: _viewModel.hasMore,
                              isLoadingMore: _viewModel.isLoadingMore,
                              onLoadMoreTap: _viewModel.loadMore,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CategoryCountPill extends StatelessWidget {
  const _CategoryCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryCta,
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusFull,
        ),
      ),
      child: Text(
        '$count Produk',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.captionSmall.copyWith(
          color: AppColors.onCta,
        ),
      ),
    );
  }
}
