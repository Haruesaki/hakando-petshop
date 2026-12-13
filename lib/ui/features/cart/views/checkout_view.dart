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
import '../view_models/checkout_view_model.dart';
import '../widgets/cart_item_card.dart';
import '../widgets/checkout_option_sheets.dart';

/// Layar 12 - Checkout.
class CheckoutView extends StatefulWidget {
  const CheckoutView({
    super.key,
    this.viewModel,
    this.directItems,
  });

  final CheckoutViewModel? viewModel;
  final List<CartItem>? directItems;

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  late final CheckoutViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        CheckoutViewModel(directItems: widget.directItems);
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _pickAddress() async {
    final chosen = await showAddressPickerSheet(
      context,
      addresses: _viewModel.addresses,
      selected: _viewModel.selectedAddress,
    );
    if (chosen != null) {
      _viewModel.selectAddress(chosen);
    }
  }

  Future<void> _pickShipping() async {
    final chosen = await showShippingPickerSheet(
      context,
      options: _viewModel.shippingOptions,
      selected: _viewModel.selectedShipping,
    );
    if (chosen != null) {
      _viewModel.selectShipping(chosen);
    }
  }

  Future<void> _pickPayment() async {
    final chosen = await showPaymentPickerSheet(
      context,
      methods: _viewModel.paymentMethods,
      selected: _viewModel.selectedPayment,
    );
    if (chosen != null) {
      _viewModel.selectPayment(chosen);
    }
  }

  Future<void> _handlePlaceOrder() async {
    HapticFeedback.lightImpact();
    final created = _viewModel.placeOrder();
    if (created == null || !mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          title: Text(
            'Pesanan Berhasil Dibuat!',
            style: AppTypography.h2,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nomor pesanan ${created.id} senilai ${created.formattedTotal} telah tercatat (${created.status.label}).',
                  style: AppTypography.bodyMd,
                ),
                const SizedBox(height: 8),
                Text(
                  'Metode: ${created.paymentMethodLabel} • ${created.shippingMethodName}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            HakandoPrimaryButton(
              label: 'Lihat Pesanan Saya',
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.orders,
                  (route) => false,
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final address = _viewModel.selectedAddress;
          final items = _viewModel.items;
          final shipping = _viewModel.selectedShipping;
          final payment = _viewModel.selectedPayment;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: Stack(
              children: [
                const ProfileDecorBackground(),
                SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.screenHorizontal,
                          AppSpacing.sm,
                          AppSpacing.screenHorizontal,
                          AppSpacing.xs,
                        ),
                        child: HakandoBackAppBar(title: 'Checkout'),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenHorizontal,
                            AppSpacing.xs,
                            AppSpacing.screenHorizontal,
                            AppSpacing.lg,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _CheckoutCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        ExcludeSemantics(
                                          child: SvgPicture.asset(
                                            'assets/icons/ic_pin.svg',
                                            width: 16,
                                            height: 16,
                                            colorFilter: const ColorFilter.mode(
                                              AppColors.primaryCta,
                                              BlendMode.srcIn,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Semantics(
                                            header: true,
                                            child: Text(
                                              'Alamat Pengiriman',
                                              style: AppTypography.title,
                                            ),
                                          ),
                                        ),
                                        HakandoTapScale(
                                          pressedScale: 0.94,
                                          semanticLabel:
                                              'Ubah alamat pengiriman',
                                          borderRadius: BorderRadius.circular(
                                            AppSpacing.radiusSm,
                                          ),
                                          onTap: _pickAddress,
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              minWidth:
                                                  AppSpacing.minTouchTarget,
                                              minHeight:
                                                  AppSpacing.minTouchTarget,
                                            ),
                                            child: Center(
                                              child: Text(
                                                'Ubah',
                                                style: AppTypography.label
                                                    .copyWith(
                                                  color: AppColors.primaryCta,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          address.recipientSummary,
                                          style: AppTypography.bodySemiBold,
                                        ),
                                        if (address.isPrimary)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.secondaryTint,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppSpacing.radiusFull,
                                              ),
                                            ),
                                            child: Text(
                                              'Utama',
                                              style: AppTypography.captionSmall
                                                  .copyWith(
                                                color: AppColors.primaryDark,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      address.fullAddress,
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              _CheckoutCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Semantics(
                                      header: true,
                                      child: Text(
                                        'Ringkasan Barang (${_viewModel.totalQuantity})',
                                        style: AppTypography.title,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    for (int i = 0; i < items.length; i++) ...[
                                      _CheckoutOrderItemRow(item: items[i]),
                                      if (i < items.length - 1)
                                        const Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                          child: Divider(
                                            height: 1,
                                            color: AppColors.divider,
                                          ),
                                        ),
                                    ],
                                    const SizedBox(height: 10),
                                    HakandoTapScale(
                                      pressedScale: 0.985,
                                      semanticLabel:
                                          'Pilih pengiriman: ${shipping.name}, ${shipping.formattedCost}',
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusSm,
                                      ),
                                      onTap: _pickShipping,
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          minHeight: AppSpacing.minTouchTarget,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.canvas,
                                          borderRadius: BorderRadius.circular(
                                            AppSpacing.radiusSm,
                                          ),
                                          border: Border.all(
                                            color: AppColors.warmBorder,
                                          ),
                                        ),
                                        child: MediaQuery.textScalerOf(context)
                                                    .scale(1) >=
                                                1.5
                                            ? Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      ExcludeSemantics(
                                                        child: SvgPicture.asset(
                                                          'assets/icons/ic_truck.svg',
                                                          width: 16,
                                                          height: 16,
                                                          colorFilter:
                                                              const ColorFilter
                                                                  .mode(
                                                            AppColors.primaryCta,
                                                            BlendMode.srcIn,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Expanded(
                                                        child: Text(
                                                          shipping.name,
                                                          style: AppTypography
                                                              .caption
                                                              .copyWith(
                                                            color:
                                                                AppColors.ink,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.end,
                                                    children: [
                                                      Text(
                                                        shipping.formattedCost,
                                                        style: AppTypography
                                                            .label
                                                            .copyWith(
                                                          color: AppColors
                                                              .primaryCta,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      ExcludeSemantics(
                                                        child: SvgPicture.asset(
                                                          'assets/icons/ic_chevron_right.svg',
                                                          width: 14,
                                                          height: 14,
                                                          colorFilter:
                                                              const ColorFilter
                                                                  .mode(
                                                            AppColors.mutedText,
                                                            BlendMode.srcIn,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              )
                                            : Row(
                                                children: [
                                                  ExcludeSemantics(
                                                    child: SvgPicture.asset(
                                                      'assets/icons/ic_truck.svg',
                                                      width: 16,
                                                      height: 16,
                                                      colorFilter:
                                                          const ColorFilter
                                                              .mode(
                                                        AppColors.primaryCta,
                                                        BlendMode.srcIn,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      shipping.name,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: AppTypography
                                                          .caption
                                                          .copyWith(
                                                        color: AppColors.ink,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    shipping.formattedCost,
                                                    style: AppTypography.label
                                                        .copyWith(
                                                      color:
                                                          AppColors.primaryCta,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  ExcludeSemantics(
                                                    child: SvgPicture.asset(
                                                      'assets/icons/ic_chevron_right.svg',
                                                      width: 14,
                                                      height: 14,
                                                      colorFilter:
                                                          const ColorFilter
                                                              .mode(
                                                        AppColors.mutedText,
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
                              const SizedBox(height: 10),
                              _CheckoutCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    HakandoTapScale(
                                      pressedScale: 0.985,
                                      semanticLabel:
                                          'Metode pembayaran: ${payment.label}. Ketuk untuk mengubah.',
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusSm,
                                      ),
                                      onTap: _pickPayment,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: AppSpacing.minTouchTarget,
                                        ),
                                        child: MediaQuery.textScalerOf(context)
                                                    .scale(1) >=
                                                1.5
                                            ? Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      ExcludeSemantics(
                                                        child: SvgPicture.asset(
                                                          'assets/icons/ic_wallet.svg',
                                                          width: 16,
                                                          height: 16,
                                                          colorFilter:
                                                              const ColorFilter
                                                                  .mode(
                                                            AppColors.primaryCta,
                                                            BlendMode.srcIn,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Expanded(
                                                        child: Text(
                                                          'Metode Pembayaran',
                                                          style: AppTypography
                                                              .title,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.end,
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          payment.label,
                                                          style: AppTypography
                                                              .label
                                                              .copyWith(
                                                            color: AppColors
                                                                .primaryCta,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      ExcludeSemantics(
                                                        child: SvgPicture.asset(
                                                          'assets/icons/ic_chevron_right.svg',
                                                          width: 14,
                                                          height: 14,
                                                          colorFilter:
                                                              const ColorFilter
                                                                  .mode(
                                                            AppColors.primaryCta,
                                                            BlendMode.srcIn,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              )
                                            : Row(
                                                children: [
                                                  ExcludeSemantics(
                                                    child: SvgPicture.asset(
                                                      'assets/icons/ic_wallet.svg',
                                                      width: 16,
                                                      height: 16,
                                                      colorFilter:
                                                          const ColorFilter
                                                              .mode(
                                                        AppColors.primaryCta,
                                                        BlendMode.srcIn,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      'Metode Pembayaran',
                                                      style:
                                                          AppTypography.title,
                                                    ),
                                                  ),
                                                  Text(
                                                    payment.label,
                                                    style: AppTypography.label
                                                        .copyWith(
                                                      color:
                                                          AppColors.primaryCta,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  ExcludeSemantics(
                                                    child: SvgPicture.asset(
                                                      'assets/icons/ic_chevron_right.svg',
                                                      width: 14,
                                                      height: 14,
                                                      colorFilter:
                                                          const ColorFilter
                                                              .mode(
                                                        AppColors.primaryCta,
                                                        BlendMode.srcIn,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),
                                    const Divider(
                                      height: 12,
                                      color: AppColors.divider,
                                    ),
                                    _FeeSummaryRow(
                                      label: 'Subtotal Barang',
                                      value: _viewModel.formattedSubtotal,
                                    ),
                                    const SizedBox(height: 6),
                                    _FeeSummaryRow(
                                      label: 'Ongkos Kirim',
                                      value: _viewModel.formattedShippingCost,
                                    ),
                                    if (_viewModel.discountAmount > 0) ...[
                                      const SizedBox(height: 6),
                                      _FeeSummaryRow(
                                        label: 'Diskon Voucher',
                                        value: _viewModel.formattedDiscount,
                                        valueColor: AppColors.successDark,
                                      ),
                                    ],
                                  ],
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
            bottomNavigationBar: TransactionStickyBar(
              totalLabel: 'Total Pembayaran',
              totalValue: _viewModel.formattedTotalPayment,
              buttonLabel: 'Buat Pesanan',
              emphasizeTotal: true,
              isLoading: _viewModel.isSubmitting,
              onButtonPressed: items.isEmpty ? null : _handlePlaceOrder,
            ),
          );
        },
      ),
    );
  }
}

class _CheckoutCard extends StatelessWidget {
  const _CheckoutCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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

class _CheckoutOrderItemRow extends StatelessWidget {
  const _CheckoutOrderItemRow({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return Row(
      crossAxisAlignment:
          isLargeText ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/ic_promo_paw.svg',
                width: 22,
                height: 22,
                colorFilter: const ColorFilter.mode(
                  AppColors.primary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.product.name,
                maxLines: isLargeText ? null : 2,
                overflow:
                    isLargeText ? TextOverflow.visible : TextOverflow.ellipsis,
                style: AppTypography.bodySemiBold,
              ),
              Text(
                '${item.quantity} × ${item.product.formattedPrice} • ${item.variant}',
                maxLines: isLargeText ? null : 2,
                overflow:
                    isLargeText ? TextOverflow.visible : TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: AppColors.mutedText,
                ),
              ),
              if (isLargeText) ...[
                const SizedBox(height: 4),
                Text(
                  item.formattedLineTotal,
                  style: AppTypography.label.copyWith(color: AppColors.ink),
                ),
              ],
            ],
          ),
        ),
        if (!isLargeText) ...[
          const SizedBox(width: 8),
          Text(
            item.formattedLineTotal,
            style: AppTypography.label.copyWith(color: AppColors.ink),
          ),
        ],
      ],
    );
  }
}

class _FeeSummaryRow extends StatelessWidget {
  const _FeeSummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    if (isLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(color: AppColors.mutedText),
          ),
          Text(
            value,
            style: AppTypography.caption.copyWith(
              color: valueColor ?? AppColors.ink,
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.caption.copyWith(color: AppColors.mutedText),
          ),
        ),
        Text(
          value,
          style: AppTypography.caption.copyWith(
            color: valueColor ?? AppColors.ink,
          ),
        ),
      ],
    );
  }
}
