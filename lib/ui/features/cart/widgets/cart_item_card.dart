import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../domain/models/transaction_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../../../core/widgets/hakando_quantity_stepper.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Checkbox bergaya hangat Hakando dengan target ketuk minimal 48 × 48 dp.
class CartCheckbox extends StatelessWidget {
  const CartCheckbox({
    super.key,
    required this.isChecked,
    required this.semanticLabel,
    required this.onTap,
  });

  final bool isChecked;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return HakandoTapScale(
      pressedScale: 0.9,
      isChecked: isChecked,
      semanticLabel: semanticLabel,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: AppSpacing.minTouchTarget,
        height: AppSpacing.minTouchTarget,
        child: Center(
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: isChecked ? AppColors.primaryCta : AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
              border: Border.all(
                color:
                    isChecked ? AppColors.primaryCta : AppColors.inputBorder,
                width: 1.5,
              ),
            ),
            child: isChecked
                ? Center(
                    child: SvgPicture.asset(
                      'assets/icons/ic_check.svg',
                      width: 12,
                      height: 12,
                      colorFilter: const ColorFilter.mode(
                        AppColors.onCta,
                        BlendMode.srcIn,
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// Kartu item keranjang sesuai komponen `Card / CartItem` pada Figma.
class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.item,
    required this.onToggleSelected,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    this.isUnavailable = false,
  });

  final CartItem item;
  final VoidCallback onToggleSelected;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;
  final bool isUnavailable;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final isOutOfStock = item.product.stock <= 0;
    final showUnavailableState = isUnavailable || isOutOfStock;
    final unavailableLabel =
        isOutOfStock ? 'Stok habis' : 'Produk tidak aktif';

    final deleteButton = Tooltip(
      excludeFromSemantics: true,
      message: 'Hapus ${item.product.name}',
      child: HakandoTapScale(
        pressedScale: 0.9,
        semanticLabel: 'Hapus ${item.product.name}',
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        onTap: () {
          HapticFeedback.lightImpact();
          onRemove();
        },
        child: SizedBox(
          width: AppSpacing.minTouchTarget,
          height: AppSpacing.minTouchTarget,
          child: Center(
            child: SvgPicture.asset(
              'assets/icons/ic_trash.svg',
              width: 18,
              height: 18,
              colorFilter: const ColorFilter.mode(
                AppColors.danger,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
      ),
    );

    final stepper = HakandoQuantityStepper(
      quantity: item.quantity,
      onDecrement: item.quantity > 1 ? onDecrement : null,
      onIncrement: showUnavailableState ? null : onIncrement,
    );

    final thumbnail = ExcludeSemantics(
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: Opacity(
          opacity: showUnavailableState ? 0.55 : 1.0,
          child: HakandoNetworkImage(
            imageUrl: item.product.imageUrl,
            fallbackAsset: 'assets/icons/ic_promo_paw.svg',
            width: 60,
            height: 60,
            fallbackSize: 28,
            fallbackColorFilter: const ColorFilter.mode(
              AppColors.primary,
              BlendMode.srcIn,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
        ),
      ),
    );

    final unavailableBadge = Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.dangerTint,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
      ),
      child: Text(
        unavailableLabel,
        style: AppTypography.captionSmall.copyWith(
          color: AppColors.dangerDark,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: showUnavailableState
              ? AppColors.danger.withValues(alpha: 0.45)
              : AppColors.warmBorder,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: isLargeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CartCheckbox(
                      isChecked: item.isSelected,
                      semanticLabel:
                          'Pilih ${item.product.name} varian ${item.variant}',
                      onTap: onToggleSelected,
                    ),
                    thumbnail,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product.name,
                            style: AppTypography.bodySemiBold.copyWith(
                              color: showUnavailableState
                                  ? AppColors.mutedText
                                  : AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Varian: ${item.variant}',
                            style: AppTypography.captionSmall.copyWith(
                              color: AppColors.mutedText,
                            ),
                          ),
                          if (showUnavailableState) unavailableBadge,
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text(
                        item.formattedLineTotal,
                        style: AppTypography.title.copyWith(
                          color: showUnavailableState
                              ? AppColors.mutedText
                              : AppColors.primaryCta,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [deleteButton, stepper],
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CartCheckbox(
                  isChecked: item.isSelected,
                  semanticLabel:
                      'Pilih ${item.product.name} varian ${item.variant}',
                  onTap: onToggleSelected,
                ),
                thumbnail,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySemiBold.copyWith(
                          color: showUnavailableState
                              ? AppColors.mutedText
                              : AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Varian: ${item.variant}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.captionSmall.copyWith(
                          color: AppColors.mutedText,
                        ),
                      ),
                      if (showUnavailableState) unavailableBadge,
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.formattedLineTotal,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.title.copyWith(
                                color: showUnavailableState
                                    ? AppColors.mutedText
                                    : AppColors.primaryCta,
                              ),
                            ),
                          ),
                          deleteButton,
                          stepper,
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// Bar bawah sticky pada 10 - Keranjang dan 12 - Checkout.
class TransactionStickyBar extends StatelessWidget {
  const TransactionStickyBar({
    super.key,
    required this.totalLabel,
    required this.totalValue,
    required this.buttonLabel,
    required this.onButtonPressed,
    this.isLoading = false,
    this.emphasizeTotal = false,
  });

  final String totalLabel;
  final String totalValue;
  final String buttonLabel;
  final VoidCallback? onButtonPressed;
  final bool isLoading;
  final bool emphasizeTotal;

  @override
  Widget build(BuildContext context) {
    final useVertical = MediaQuery.textScalerOf(context).scale(1) >= 1.3;

    final totalWidget = Semantics(
      container: true,
      liveRegion: true,
      child: MergeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              totalLabel,
              style: AppTypography.caption.copyWith(
                color: AppColors.mutedText,
              ),
            ),
            Text(
              totalValue,
              style: AppTypography.h2.copyWith(
                color: emphasizeTotal ? AppColors.primaryCta : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.warmBorder),
        ),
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
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            12,
            AppSpacing.screenHorizontal,
            12,
          ),
          child: useVertical
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    totalWidget,
                    const SizedBox(height: 8),
                    HakandoPrimaryButton(
                      label: buttonLabel,
                      isLoading: isLoading,
                      onPressed: onButtonPressed,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: totalWidget),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 162,
                      child: HakandoPrimaryButton(
                        label: buttonLabel,
                        isLoading: isLoading,
                        onPressed: onButtonPressed,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
