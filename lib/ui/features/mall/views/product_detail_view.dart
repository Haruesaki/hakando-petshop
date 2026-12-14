import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/catalog_models.dart';
import '../../../../domain/models/transaction_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_filter_chip.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/product_detail_view_model.dart';
import '../widgets/product_detail_widgets.dart';

/// Layar 08 - Detail Barang dengan galeri, pemilih varian ukuran,
/// deskripsi & ulasan, serta sticky bottom bar Chat + Keranjang + Beli.
class ProductDetailView extends StatefulWidget {
  const ProductDetailView({
    super.key,
    required this.product,
    this.viewModel,
  });

  final ProductItem product;
  final ProductDetailViewModel? viewModel;

  @override
  State<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends State<ProductDetailView> {
  late final ProductDetailViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        ProductDetailViewModel(product: widget.product);
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: AppTypography.bodyMd.copyWith(color: AppColors.onCta),
          ),
          backgroundColor: AppColors.primaryDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
        ),
      );
  }

  void _showReviewsSheet(List<ProductReview> reviews) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.md,
                AppSpacing.screenHorizontal,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Ulasan Pembeli', style: AppTypography.title),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (reviews.isEmpty)
                    Text(
                      'Belum ada ulasan untuk produk ini.',
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.mutedText,
                      ),
                    )
                  else
                    for (final review in reviews) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/icons/ic_star.svg',
                                  width: 13,
                                  height: 13,
                                  excludeFromSemantics: true,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    '${review.rating.toStringAsFixed(1)} • ${review.author}',
                                    style: AppTypography.label,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              review.comment,
                              style: AppTypography.bodyMd.copyWith(
                                color: AppColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.divider),
                    ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final product = _viewModel.product;
          final firstReview =
              product.reviews.isNotEmpty ? product.reviews.first : null;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProductGalleryHero(
                    slideCount: product.gallerySlideCount,
                    activeSlideIndex: _viewModel.activeSlideIndex,
                    isFavorite: _viewModel.isFavorite,
                    cartCount: _viewModel.cartCount,
                    imageUrl: product.imageUrl,
                    onSlideChanged: _viewModel.setSlideIndex,
                    onBackTap: () => Navigator.of(context).maybePop(),
                    onFavoriteTap: () {
                      HapticFeedback.selectionClick();
                      _viewModel.toggleFavorite();
                    },
                    onCartTap: () => Navigator.of(context).pushNamed(
                      AppRoutes.cart,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      12,
                      AppSpacing.screenHorizontal,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DetailCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.secondaryTint,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusFull,
                                      ),
                                    ),
                                    child: Text(
                                      product.categoryLabel,
                                      style: AppTypography.captionSmall.copyWith(
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                  Semantics(
                                    label:
                                        'Rating ${product.rating.toStringAsFixed(1)} dari ${product.reviewCount} ulasan, ${product.soldCount} terjual',
                                    excludeSemantics: true,
                                    child: MergeSemantics(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SvgPicture.asset(
                                            'assets/icons/ic_star.svg',
                                            width: 13,
                                            height: 13,
                                            excludeFromSemantics: true,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            product.rating.toStringAsFixed(1),
                                            style:
                                                AppTypography.caption.copyWith(
                                              color: AppColors.ink,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              '(${product.reviewCount}) • ${product.soldCount} terjual',
                                              maxLines: isLargeText ? 2 : 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.captionSmall
                                                  .copyWith(
                                                color: AppColors.mutedText,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Semantics(
                                header: true,
                                child: Text(
                                  product.name,
                                  style: AppTypography.h2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  Text(
                                    product.formattedPrice,
                                    style: AppTypography.h2.copyWith(
                                      color: AppColors.primaryCta,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _viewModel.isOutOfStock
                                          ? AppColors.dangerTint
                                          : AppColors.successTint,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusFull,
                                      ),
                                    ),
                                    child: Text(
                                      _viewModel.isOutOfStock
                                          ? 'Stok Habis'
                                          : 'Stok: ${product.stock}',
                                      style:
                                          AppTypography.captionSmall.copyWith(
                                        color: _viewModel.isOutOfStock
                                            ? AppColors.dangerDark
                                            : AppColors.successDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Semantics(
                                header: true,
                                child: Text(
                                  'Pilih Ukuran',
                                  style: AppTypography.label,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  for (final variant in product.variants)
                                    HakandoFilterChip(
                                      label: variant,
                                      isSelected:
                                          _viewModel.selectedVariant == variant,
                                      onTap: () =>
                                          _viewModel.selectVariant(variant),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _DetailCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  'Deskripsi Produk',
                                  style: AppTypography.title,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                product.description,
                                style: AppTypography.bodyMd.copyWith(
                                  color: AppColors.mutedText,
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Divider(
                                height: 1,
                                color: AppColors.divider,
                              ),
                              const SizedBox(height: 4),
                              HakandoTapScale(
                                pressedScale: 0.985,
                                semanticLabel: firstReview != null
                                    ? 'Lihat semua ulasan pembeli. ${firstReview.author}: ${firstReview.comment}'
                                    : 'Lihat ulasan pembeli',
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusSm,
                                ),
                                onTap: () => _showReviewsSheet(product.reviews),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: AppSpacing.minTouchTarget,
                                  ),
                                  child: Row(
                                    children: [
                                      SvgPicture.asset(
                                        'assets/icons/ic_star.svg',
                                        width: 13,
                                        height: 13,
                                        excludeFromSemantics: true,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          firstReview != null
                                              ? '${firstReview.rating.toStringAsFixed(1)} • ${firstReview.author}: ${firstReview.comment}'
                                              : 'Belum ada ulasan pembeli',
                                          maxLines: isLargeText ? 3 : 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.ink,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: AppColors.mutedText,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: ProductStickyActionBar(
              onChatTap: () => Navigator.of(context).pushNamed(
                AppRoutes.chatRoom,
                arguments: ChatRoomRouteArguments(
                  threadId: 'thread-seller',
                  product: product,
                ),
              ),
              onAddToCartTap:
                  (_viewModel.isOutOfStock || _viewModel.isAddingToCart)
                      ? null
                      : () async {
                          HapticFeedback.lightImpact();
                          final added = await _viewModel.addToCart();
                          if (!mounted) return;
                          if (added) {
                            _showFeedback(
                              '${product.name} (${_viewModel.selectedVariant}) ditambahkan ke keranjang.',
                            );
                          } else {
                            _showFeedback(
                              _viewModel.cartError ??
                                  'Gagal menambahkan produk ke keranjang.',
                            );
                          }
                        },
              onBuyNowTap: _viewModel.isOutOfStock
                  ? null
                  : () => Navigator.of(context).pushNamed(
                        AppRoutes.checkout,
                        arguments: CheckoutRouteArguments(
                          directItems: [
                            CartItem(
                              product: product,
                              variant: _viewModel.selectedVariant,
                              quantity: 1,
                            ),
                          ],
                        ),
                      ),
            ),
          );
        },
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.warmBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
