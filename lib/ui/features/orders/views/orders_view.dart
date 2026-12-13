import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/transaction_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_bottom_nav.dart';
import '../../../core/widgets/hakando_filter_chip.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../../../core/widgets/hakando_tab_app_bar.dart';
import '../../cart/widgets/checkout_option_sheets.dart';
import '../../profile/widgets/profile_decor_background.dart';
import '../view_models/orders_view_model.dart';
import '../widgets/order_card.dart';

/// Layar 07 - Pesanan.
class OrdersView extends StatefulWidget {
  const OrdersView({
    super.key,
    this.viewModel,
    this.initialFilter,
  });

  final OrdersViewModel? viewModel;
  final OrderStatus? initialFilter;

  @override
  State<OrdersView> createState() => _OrdersViewState();
}

class _OrdersViewState extends State<OrdersView> {
  late final OrdersViewModel _viewModel;
  late final bool _ownsViewModel;

  static const List<({OrderStatus? status, String label})> _tabs = [
    (status: null, label: 'Semua'),
    (status: OrderStatus.belumBayar, label: 'Belum Bayar'),
    (status: OrderStatus.dikemas, label: 'Dikemas'),
    (status: OrderStatus.dikirim, label: 'Dikirim'),
    (status: OrderStatus.selesai, label: 'Selesai'),
  ];

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        OrdersViewModel(initialFilter: widget.initialFilter);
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

  void _onBottomNavTap(int index) {
    if (index == 2) return;
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      case 1:
        Navigator.of(context).pushReplacementNamed(AppRoutes.mall);
      case 3:
        Navigator.of(context).pushReplacementNamed(
          AppRoutes.profile,
          arguments: const ProfileRouteArguments(isVerifiedOnline: true),
        );
    }
  }

  Future<void> _handleOrderAction(OrderRecord order) async {
    switch (order.status) {
      case OrderStatus.belumBayar:
        await _openPaymentSheet(order);
      case OrderStatus.dikemas:
        await Navigator.of(context).pushNamed(
          AppRoutes.chatRoom,
          arguments: ChatRoomRouteArguments(
            threadId: 'thread-seller',
            product: order.items.first.product,
            orderId: order.id,
          ),
        );
      case OrderStatus.dikirim:
        await _openTrackingSheet(order);
      case OrderStatus.selesai:
        if (order.hasReviewed) {
          _viewModel.reorderItems(order);
          _showFeedback('Produk pesanan ${order.id} ditambahkan ke keranjang.');
        } else {
          await _openReviewSheet(order);
        }
    }
  }

  Future<void> _openPaymentSheet(OrderRecord order) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (sheetContext) {
        final isLargeText = MediaQuery.textScalerOf(sheetContext).scale(1) >= 1.5;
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
                const HakandoSheetHeader(title: 'Konfirmasi Pembayaran'),
                const SizedBox(height: 8),
                Text(
                  'Pesanan ${order.id} • ${order.paymentMethodLabel}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.mutedText,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(color: AppColors.warmBorder),
                  ),
                  child: isLargeText
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Tagihan',
                              style: AppTypography.bodySemiBold,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              order.formattedTotal,
                              style: AppTypography.h2.copyWith(
                                color: AppColors.primaryCta,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Total Tagihan',
                                style: AppTypography.bodySemiBold,
                              ),
                            ),
                            Text(
                              order.formattedTotal,
                              style: AppTypography.h2.copyWith(
                                color: AppColors.primaryCta,
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 16),
                HakandoPrimaryButton(
                  label: 'Bayar Sekarang',
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _viewModel.payOrder(order.id);
                    _showFeedback(
                      'Pembayaran ${order.id} berhasil! Pesanan sedang dikemas.',
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openTrackingSheet(OrderRecord order) async {
    await showModalBottomSheet<void>(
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
                const HakandoSheetHeader(title: 'Lacak Pengiriman'),
                const SizedBox(height: 6),
                Text(
                  '${order.shippingMethodName} • Resi ${order.trackingCode}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.mutedText,
                  ),
                ),
                const SizedBox(height: 14),
                const _TrackingStep(
                  title: 'Paket dalam perjalanan ke alamatmu',
                  time: 'Hari ini, 08:20 WIB',
                  isActive: true,
                ),
                const _TrackingStep(
                  title: 'Paket telah diserahkan ke kurir',
                  time: 'Kemarin, 17:45 WIB',
                  isActive: false,
                ),
                const _TrackingStep(
                  title: 'Pesanan dikemas oleh Hakando Official Store',
                  time: 'Kemarin, 14:10 WIB',
                  isActive: false,
                ),
                const SizedBox(height: 12),
                HakandoPrimaryButton(
                  label: 'Pesanan Diterima',
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _viewModel.confirmDelivered(order.id);
                    _showFeedback('Pesanan ${order.id} telah selesai.');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openReviewSheet(OrderRecord order) async {
    await showModalBottomSheet<void>(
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
                const HakandoSheetHeader(title: 'Beri Ulasan Produk'),
                const SizedBox(height: 6),
                Text(
                  order.items.first.product.name,
                  style: AppTypography.bodySemiBold,
                ),
                const SizedBox(height: 10),
                Semantics(
                  label: 'Rating 5 dari 5 bintang',
                  excludeSemantics: true,
                  child: Row(
                    children: List.generate(
                      5,
                      (i) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: SvgPicture.asset(
                          'assets/icons/ic_star.svg',
                          width: 24,
                          height: 24,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                HakandoPrimaryButton(
                  label: 'Kirim Ulasan Bintang 5',
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _viewModel.submitReview(order.id);
                    _showFeedback('Terima kasih atas ulasanmu untuk ${order.id}!');
                  },
                ),
              ],
            ),
          ),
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
          final orders = _viewModel.orders;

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
                          0,
                        ),
                        child: HakandoTabAppBar(
                          title: 'Pesanan',
                          hasUnreadChat: _viewModel.hasUnreadChat,
                          cartCount: _viewModel.cartCount,
                          onChatTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.chats,
                          ),
                          onCartTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.cart,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenHorizontal,
                        ),
                        child: Row(
                          children: [
                            for (int index = 0;
                                index < _tabs.length;
                                index++) ...[
                              HakandoFilterChip(
                                label: _tabs[index].label,
                                isSelected: _viewModel.selectedFilter ==
                                    _tabs[index].status,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  _viewModel.selectFilter(_tabs[index].status);
                                },
                              ),
                              if (index < _tabs.length - 1)
                                const SizedBox(width: AppSpacing.sm),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: orders.isEmpty
                            ? Center(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.all(
                                    AppSpacing.screenHorizontal,
                                  ),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.all(AppSpacing.lg),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusLg,
                                      ),
                                      border: Border.all(
                                        color: AppColors.warmBorder,
                                      ),
                                    ),
                                    child: Semantics(
                                      container: true,
                                      liveRegion: true,
                                      child: MergeSemantics(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Belum Ada Pesanan',
                                              textAlign: TextAlign.center,
                                              style: AppTypography.title,
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              'Belum ada pesanan untuk status ini.',
                                              textAlign: TextAlign.center,
                                              style: AppTypography.bodyMd
                                                  .copyWith(
                                                color: AppColors.mutedText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.screenHorizontal,
                                  4,
                                  AppSpacing.screenHorizontal,
                                  AppSpacing.lg,
                                ),
                                itemCount: orders.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final order = orders[index];
                                  return OrderCard(
                                    order: order,
                                    onActionTap: () =>
                                        _handleOrderAction(order),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            bottomNavigationBar: HakandoBottomNav(
              currentIndex: 2,
              onTap: _onBottomNavTap,
            ),
          );
        },
      ),
    );
  }
}

class _TrackingStep extends StatelessWidget {
  const _TrackingStep({
    required this.title,
    required this.time,
    required this.isActive,
  });

  final String title;
  final String time;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        label: '${isActive ? 'Status saat ini: ' : ''}$title, $time',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: isActive
                    ? const Icon(
                        Icons.local_shipping_rounded,
                        size: 16,
                        color: AppColors.primaryCta,
                      )
                    : Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppColors.warmBorder,
                          shape: BoxShape.circle,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isActive ? 'Saat ini: $title' : title,
                      style: isActive
                          ? AppTypography.bodySemiBold
                          : AppTypography.bodyMd.copyWith(
                              color: AppColors.mutedText,
                            ),
                    ),
                    Text(
                      time,
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
