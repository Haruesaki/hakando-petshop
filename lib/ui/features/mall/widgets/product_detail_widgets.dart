import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../../../core/widgets/hakando_secondary_button.dart';
import '../../../core/widgets/hakando_tab_app_bar.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Bagian galeri hero dan header mengambang (Kembali, Favorit, Keranjang)
/// untuk layar 08 - Detail Barang.
class ProductGalleryHero extends StatefulWidget {
  const ProductGalleryHero({
    super.key,
    required this.slideCount,
    required this.activeSlideIndex,
    required this.isFavorite,
    required this.cartCount,
    required this.onSlideChanged,
    required this.onBackTap,
    required this.onFavoriteTap,
    required this.onCartTap,
    this.imageUrl,
  });

  final int slideCount;
  final int activeSlideIndex;
  final bool isFavorite;
  final int cartCount;
  final ValueChanged<int> onSlideChanged;
  final VoidCallback onBackTap;
  final VoidCallback onFavoriteTap;
  final VoidCallback onCartTap;
  final String? imageUrl;

  @override
  State<ProductGalleryHero> createState() => _ProductGalleryHeroState();
}

class _ProductGalleryHeroState extends State<ProductGalleryHero> {
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.activeSlideIndex);
  }

  @override
  void didUpdateWidget(covariant ProductGalleryHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeSlideIndex != widget.activeSlideIndex &&
        _controller.hasClients &&
        _controller.page?.round() != widget.activeSlideIndex) {
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      if (disableAnimations) {
        _controller.jumpToPage(widget.activeSlideIndex);
      } else {
        _controller.animateToPage(
          widget.activeSlideIndex,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  void _stepSlide(int delta, int totalSlides) {
    final next = (widget.activeSlideIndex + delta).clamp(0, totalSlides - 1);
    if (next == widget.activeSlideIndex) return;
    widget.onSlideChanged(next);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final totalSlides = widget.slideCount < 1 ? 1 : widget.slideCount;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Container(
      height: 248 + topPadding,
      color: AppColors.secondaryTint,
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: Stack(
          children: [
            Positioned.fill(
              child: FocusTraversalOrder(
                order: const NumericFocusOrder(2),
                child: Semantics(
                  sortKey: const OrdinalSortKey(2.0),
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: totalSlides,
                    onPageChanged: widget.onSlideChanged,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Semantics(
                          image: true,
                          label:
                              'Foto produk slide ${index + 1} dari $totalSlides',
                          child: HakandoNetworkImage(
                            imageUrl: widget.imageUrl,
                            fallbackAsset: 'assets/icons/ic_product_hero.svg',
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                            fallbackSize: 96,
                            fallbackPadding: EdgeInsets.only(
                              top: topPadding + 18,
                            ),
                          ),
                        );
                      }
                      return Center(
                        child: Padding(
                          padding: EdgeInsets.only(top: topPadding + 18),
                          child: Semantics(
                            image: true,
                            label:
                                'Foto produk slide ${index + 1} dari $totalSlides',
                            child: SvgPicture.asset(
                              index.isEven
                                  ? 'assets/icons/ic_product_hero.svg'
                                  : 'assets/icons/ic_product_placeholder.svg',
                              width: 96,
                              height: 96,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            if (totalSlides > 1) ...[
              Positioned(
                left: 8,
                top: topPadding + 106,
                child: FocusTraversalOrder(
                  order: const NumericFocusOrder(3),
                  child: Semantics(
                    sortKey: const OrdinalSortKey(3.0),
                    child: HakandoTapScale(
                      pressedScale: 0.9,
                      semanticLabel: 'Foto produk sebelumnya',
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusFull,
                      ),
                      onTap: widget.activeSlideIndex > 0
                          ? () => _stepSlide(-1, totalSlides)
                          : null,
                      child: SizedBox(
                        width: AppSpacing.minTouchTarget,
                        height: AppSpacing.minTouchTarget,
                        child: Center(
                          child: Icon(
                            Icons.chevron_left_rounded,
                            size: 24,
                            color: widget.activeSlideIndex > 0
                                ? AppColors.primaryDark
                                : AppColors.inputBorder,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                top: topPadding + 106,
                child: FocusTraversalOrder(
                  order: const NumericFocusOrder(4),
                  child: Semantics(
                    sortKey: const OrdinalSortKey(4.0),
                    child: HakandoTapScale(
                      pressedScale: 0.9,
                      semanticLabel: 'Foto produk berikutnya',
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusFull,
                      ),
                      onTap: widget.activeSlideIndex < totalSlides - 1
                          ? () => _stepSlide(1, totalSlides)
                          : null,
                      child: SizedBox(
                        width: AppSpacing.minTouchTarget,
                        height: AppSpacing.minTouchTarget,
                        child: Center(
                          child: Icon(
                            Icons.chevron_right_rounded,
                            size: 24,
                            color: widget.activeSlideIndex < totalSlides - 1
                                ? AppColors.primaryDark
                                : AppColors.inputBorder,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            Positioned(
              top: topPadding + AppSpacing.xs,
              left: AppSpacing.screenHorizontal - 4,
              right: AppSpacing.screenHorizontal - 4,
              child: FocusTraversalOrder(
                order: const NumericFocusOrder(1),
                child: Semantics(
                  sortKey: const OrdinalSortKey(1.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      HakandoCircleActionButton(
                        iconAsset: 'assets/icons/ic_arrow_left.svg',
                        tooltip: 'Kembali',
                        semanticLabel: 'Kembali',
                        onTap: widget.onBackTap,
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HakandoCircleActionButton(
                            iconAsset: 'assets/icons/ic_heart.svg',
                            tooltip: widget.isFavorite
                                ? 'Hapus dari favorit'
                                : 'Simpan ke favorit',
                            semanticLabel: widget.isFavorite
                                ? 'Hapus produk dari favorit'
                                : 'Simpan produk ke favorit',
                            iconColor: widget.isFavorite
                                ? AppColors.danger
                                : AppColors.ink,
                            onTap: widget.onFavoriteTap,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          HakandoCircleActionButton(
                            iconAsset: 'assets/icons/ic_cart.svg',
                            tooltip: 'Keranjang',
                            semanticLabel: widget.cartCount > 0
                                ? 'Keranjang, ${widget.cartCount} barang'
                                : 'Keranjang',
                            badgeCount: widget.cartCount,
                            onTap: widget.onCartTap,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 14,
              left: 0,
              right: 0,
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(totalSlides, (index) {
                    final isSelected = index == widget.activeSlideIndex;
                    return AnimatedContainer(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: isSelected ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryCta
                            : AppColors.warmBorder,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusFull,
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
            Positioned(
              bottom: 10,
              right: AppSpacing.screenHorizontal,
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                    border: Border.all(color: AppColors.warmBorder),
                  ),
                  child: Text(
                    '${widget.activeSlideIndex + 1} / $totalSlides',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sticky bottom bar wajib pada 08 - Detail Barang:
/// Chat Seller + (+ Keranjang) + Beli Sekarang.
class ProductStickyActionBar extends StatelessWidget {
  const ProductStickyActionBar({
    super.key,
    required this.onChatTap,
    required this.onAddToCartTap,
    required this.onBuyNowTap,
  });

  final VoidCallback onChatTap;
  final VoidCallback? onAddToCartTap;
  final VoidCallback? onBuyNowTap;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.warmBorder)),
        boxShadow: [
          BoxShadow(
            color: AppColors.bottomNavShadow,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: 12,
          ),
          child: isLargeText
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _ChatSquareButton(onTap: onChatTap),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: HakandoSecondaryButton(
                            label: '+ Keranjang',
                            isFullWidth: true,
                            onPressed: onAddToCartTap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    HakandoPrimaryButton(
                      label: 'Beli Sekarang',
                      onPressed: onBuyNowTap,
                    ),
                  ],
                )
              : Row(
                  children: [
                    _ChatSquareButton(onTap: onChatTap),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: HakandoSecondaryButton(
                        label: '+ Keranjang',
                        isFullWidth: true,
                        onPressed: onAddToCartTap,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: HakandoPrimaryButton(
                        label: 'Beli Sekarang',
                        onPressed: onBuyNowTap,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ChatSquareButton extends StatelessWidget {
  const _ChatSquareButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      excludeFromSemantics: true,
      message: 'Chat Seller',
      child: HakandoTapScale(
        pressedScale: 0.94,
        semanticLabel: 'Chat Seller',
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        onTap: onTap,
        child: Container(
          width: AppSpacing.minTouchTarget,
          height: AppSpacing.minTouchTarget,
          decoration: BoxDecoration(
            color: AppColors.secondaryTint,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: AppColors.warmBorder),
          ),
          child: Center(
            child: SvgPicture.asset(
              'assets/icons/ic_chat.svg',
              width: 20,
              height: 20,
              excludeFromSemantics: true,
              colorFilter: const ColorFilter.mode(
                AppColors.primaryDark,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
