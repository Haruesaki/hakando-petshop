import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/transaction_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_back_app_bar.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../../profile/widgets/profile_decor_background.dart';
import '../view_models/cart_view_model.dart';
import '../widgets/cart_item_card.dart';
import '../widgets/checkout_option_sheets.dart';

/// Layar 10 - Keranjang.
class CartView extends StatefulWidget {
  const CartView({super.key, this.viewModel});

  final CartViewModel? viewModel;

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  late final CartViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? CartViewModel();
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _openVoucherSheet() async {
    final selected = await showModalBottomSheet<PromoVoucher?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (context) {
        final current = _viewModel.appliedVoucher;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HakandoSheetHeader(title: 'Pilih Voucher Promo'),
                const SizedBox(height: AppSpacing.md),
                for (final voucher in _viewModel.availableVouchers)
                  _VoucherOptionTile(
                    voucher: voucher,
                    isSelected: current?.code == voucher.code,
                    onTap: () => Navigator.of(context).pop(voucher),
                  ),
                HakandoTapScale(
                  pressedScale: 0.98,
                  isSelected: current == null,
                  semanticLabel: 'Jangan gunakan voucher',
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  onTap: () => Navigator.of(context).pop(null),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Jangan gunakan voucher',
                              style: AppTypography.bodySemiBold.copyWith(
                                color: AppColors.mutedText,
                              ),
                            ),
                          ),
                          if (current == null)
                            const ExcludeSemantics(
                              child: Icon(
                                Icons.check_rounded,
                                color: AppColors.primaryCta,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    if (selected != _viewModel.appliedVoucher) {
      _viewModel.selectVoucher(selected);
    }
  }

  void _openCheckout() {
    if (!_viewModel.hasSelectedItems) return;
    Navigator.of(context).pushNamed(
      AppRoutes.checkout,
      arguments: const CheckoutRouteArguments(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final items = _viewModel.items;
          final voucher = _viewModel.appliedVoucher;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: Stack(
              children: [
                const ProfileDecorBackground(),
                SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenHorizontal,
                          AppSpacing.sm,
                          AppSpacing.screenHorizontal,
                          AppSpacing.xs,
                        ),
                        child: HakandoBackAppBar(
                          title: 'Keranjang (${_viewModel.totalBadgeCount})',
                        ),
                      ),
                      Expanded(
                        child: items.isEmpty
                            ? _EmptyCartState(
                                onShopTap: () => Navigator.of(context)
                                    .pushReplacementNamed(AppRoutes.mall),
                              )
                            : SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.screenHorizontal,
                                  AppSpacing.xs,
                                  AppSpacing.screenHorizontal,
                                  AppSpacing.lg,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.fromLTRB(
                                        4,
                                        4,
                                        8,
                                        4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusMd,
                                        ),
                                        border: Border.all(
                                          color: AppColors.warmBorder,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          CartCheckbox(
                                            isChecked: _viewModel.allSelected,
                                            semanticLabel:
                                                'Pilih semua ${_viewModel.totalProductCount} produk di keranjang',
                                            onTap: _viewModel.toggleSelectAll,
                                          ),
                                          Expanded(
                                            child: ExcludeSemantics(
                                              child: Text(
                                                'Pilih Semua (${_viewModel.totalProductCount} produk)',
                                                maxLines: MediaQuery.textScalerOf(
                                                                context)
                                                            .scale(1) >=
                                                        1.5
                                                    ? null
                                                    : 2,
                                                overflow: MediaQuery.textScalerOf(
                                                                context)
                                                            .scale(1) >=
                                                        1.5
                                                    ? TextOverflow.visible
                                                    : TextOverflow.ellipsis,
                                                style:
                                                    AppTypography.bodySemiBold,
                                              ),
                                            ),
                                          ),
                                          HakandoTapScale(
                                            pressedScale: 0.94,
                                            semanticLabel:
                                                'Hapus produk terpilih',
                                            borderRadius: BorderRadius.circular(
                                              AppSpacing.radiusSm,
                                            ),
                                            onTap: _viewModel.hasSelectedItems
                                                ? () {
                                                    HapticFeedback
                                                        .lightImpact();
                                                    _viewModel
                                                        .removeSelectedItems();
                                                  }
                                                : null,
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                minWidth:
                                                    AppSpacing.minTouchTarget,
                                                minHeight:
                                                    AppSpacing.minTouchTarget,
                                              ),
                                              child: Center(
                                                child: Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                  ),
                                                  child: Text(
                                                    'Hapus',
                                                    style: AppTypography.label
                                                        .copyWith(
                                                      color: _viewModel
                                                              .hasSelectedItems
                                                          ? AppColors.danger
                                                          : AppColors.mutedText,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    for (final item in items) ...[
                                      CartItemCard(
                                        item: item,
                                        onToggleSelected: () => _viewModel
                                            .toggleItemSelected(item.key),
                                        onIncrement: () =>
                                            _viewModel.incrementItem(
                                          item.key,
                                          item.quantity,
                                        ),
                                        onDecrement: () =>
                                            _viewModel.decrementItem(
                                          item.key,
                                          item.quantity,
                                        ),
                                        onRemove: () =>
                                            _viewModel.removeItem(item.key),
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                    HakandoTapScale(
                                      pressedScale: 0.985,
                                      semanticLabel: voucher != null
                                          ? 'Voucher promo aktif ${voucher.code}. Ketuk untuk mengganti.'
                                          : 'Pakai Voucher Promo Hakando',
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusMd,
                                      ),
                                      onTap: _openVoucherSheet,
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          minHeight: AppSpacing.minTouchTarget,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.secondaryTint,
                                          borderRadius: BorderRadius.circular(
                                            AppSpacing.radiusMd,
                                          ),
                                          border: Border.all(
                                            color: AppColors.warmBorder,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            ExcludeSemantics(
                                              child: SvgPicture.asset(
                                                'assets/icons/ic_voucher.svg',
                                                width: 18,
                                                height: 18,
                                                colorFilter:
                                                    const ColorFilter.mode(
                                                  AppColors.primaryDark,
                                                  BlendMode.srcIn,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    voucher != null
                                                        ? 'Voucher ${voucher.code} aktif'
                                                        : 'Pakai Voucher Promo Hakando',
                                                    style: AppTypography.label
                                                        .copyWith(
                                                      color:
                                                          AppColors.primaryDark,
                                                    ),
                                                  ),
                                                  if (voucher != null)
                                                    Text(
                                                      voucher.title,
                                                      style: AppTypography
                                                          .captionSmall
                                                          .copyWith(
                                                        color: AppColors
                                                            .mutedText,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            ExcludeSemantics(
                                              child: SvgPicture.asset(
                                                'assets/icons/ic_chevron_right.svg',
                                                width: 16,
                                                height: 16,
                                                colorFilter:
                                                    const ColorFilter.mode(
                                                  AppColors.primaryDark,
                                                  BlendMode.srcIn,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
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
            bottomNavigationBar: items.isEmpty
                ? null
                : TransactionStickyBar(
                    totalLabel: 'Total Belanja',
                    totalValue: _viewModel.formattedSelectedSubtotal,
                    buttonLabel: 'Checkout (${_viewModel.selectedItemCount})',
                    onButtonPressed:
                        _viewModel.hasSelectedItems ? _openCheckout : null,
                  ),
          );
        },
      ),
    );
  }
}

class _VoucherOptionTile extends StatelessWidget {
  const _VoucherOptionTile({
    required this.voucher,
    required this.isSelected,
    required this.onTap,
  });

  final PromoVoucher voucher;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HakandoTapScale(
        pressedScale: 0.98,
        isSelected: isSelected,
        semanticLabel:
            '${voucher.code}, ${voucher.title}. ${voucher.description}',
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.secondaryTint : AppColors.canvas,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: isSelected ? AppColors.primaryCta : AppColors.warmBorder,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${voucher.code} • ${voucher.title}',
                      style: AppTypography.bodySemiBold,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      voucher.description,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const ExcludeSemantics(
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primaryCta,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCartState extends StatelessWidget {
  const _EmptyCartState({required this.onShopTap});

  final VoidCallback onShopTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.secondaryTint,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/ic_cart.svg',
                      width: 28,
                      height: 28,
                      colorFilter: const ColorFilter.mode(
                        AppColors.primaryCta,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Semantics(
                container: true,
                liveRegion: true,
                child: MergeSemantics(
                  child: Column(
                    children: [
                      Text(
                        'Keranjang Belanjamu Kosong',
                        textAlign: TextAlign.center,
                        style: AppTypography.title,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Yuk jelajahi makanan, pasir, vitamin, dan mainan favorit anabulmu di Hakando Mall.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              HakandoPrimaryButton(
                label: 'Belanja di Mall',
                onPressed: onShopTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
