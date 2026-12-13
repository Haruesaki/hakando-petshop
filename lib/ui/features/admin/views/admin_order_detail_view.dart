import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/admin_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_orders_view_model.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A08 - Detail Pesanan Admin & Input Nomor Resi.
class AdminOrderDetailView extends StatefulWidget {
  const AdminOrderDetailView({
    super.key,
    required this.orderId,
    this.viewModel,
  });

  final String orderId;
  final AdminOrdersViewModel? viewModel;

  @override
  State<AdminOrderDetailView> createState() => _AdminOrderDetailViewState();
}

class _AdminOrderDetailViewState extends State<AdminOrderDetailView> {
  late final AdminOrdersViewModel _viewModel;
  late final bool _ownsViewModel;
  late final TextEditingController _trackingController;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminOrdersViewModel();
    final order = _viewModel.getOrderById(widget.orderId);
    _trackingController = TextEditingController(
      text: order?.trackingNumber ?? '',
    );
  }

  @override
  void dispose() {
    _trackingController.dispose();
    if (_ownsViewModel) _viewModel.dispose();
    super.dispose();
  }

  void _handlePrimaryAction(AdminOrder order) {
    if (order.status == AdminOrderStatus.menunggu) {
      _viewModel.confirmOrder(order.id);
      showAdminSnackBar(
        context,
        'Pesanan ${order.id} dikonfirmasi. Silakan kemas & input resi.',
      );
      return;
    }

    final resi = _trackingController.text.trim();
    if (resi.isEmpty) {
      showAdminSnackBar(context, 'Masukkan nomor resi terlebih dahulu.');
      return;
    }

    _viewModel.shipOrder(order.id, trackingNumber: resi);
    showAdminSnackBar(
      context,
      'Resi $resi tersimpan. Pesanan ${order.id} ditandai Dikirim.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final order = _viewModel.getOrderById(widget.orderId);
          if (order == null) {
            return Scaffold(
              backgroundColor: AppColors.canvas,
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                  child: Column(
                    children: [
                      const AdminBackHeader(title: 'Detail Pesanan'),
                      const Spacer(),
                      Text('Pesanan tidak ditemukan.', style: AppTypography.bodyMd),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            );
          }

          final (badgeBg, badgeFg) = switch (order.status) {
            AdminOrderStatus.menunggu =>
              (AppColors.dangerTint, AppColors.dangerDark),
            AdminOrderStatus.dikemas =>
              (AppColors.secondaryTint, AppColors.primaryDark),
            AdminOrderStatus.dikirim =>
              (AppColors.secondaryTint, AppColors.primaryCta),
            AdminOrderStatus.selesai =>
              (AppColors.successTint, AppColors.successDark),
          };

          final ctaLabel = switch (order.status) {
            AdminOrderStatus.menunggu => 'Konfirmasi Pesanan',
            AdminOrderStatus.dikemas => 'Simpan Resi & Kirim',
            AdminOrderStatus.dikirim => 'Perbarui Nomor Resi',
            AdminOrderStatus.selesai => 'Pesanan Selesai',
          };

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.screenTop,
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AdminBackHeader(title: 'Detail Pesanan'),
                    const SizedBox(height: 18),

                    // Kartu Nomor Order & Pembeli
                    AdminSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  order.id,
                                  style: AppTypography.title.copyWith(
                                    fontSize: 17,
                                  ),
                                ),
                              ),
                              AdminPillBadge(
                                label: order.status.label,
                                backgroundColor: badgeBg,
                                foregroundColor: badgeFg,
                                showDot: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${order.fullDateLabel} • Pembayaran: ${order.paymentSubtitle}',
                            style: AppTypography.captionSmall.copyWith(
                              color: AppColors.mutedText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Pembeli: ${order.buyerName} (${order.buyerPhone})',
                            style: AppTypography.bodySemiBold.copyWith(
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Kartu Alamat Pengiriman
                    AdminSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 19,
                                color: AppColors.primaryCta,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Alamat Pengiriman',
                                style: AppTypography.bodySemiBold,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            order.shippingAddress,
                            style: AppTypography.bodyMd.copyWith(
                              fontSize: 13.5,
                              color: AppColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Kartu Daftar Barang
                    AdminSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daftar Barang (${order.items.length} Item)',
                            style: AppTypography.bodySemiBold,
                          ),
                          const SizedBox(height: 12),
                          for (int i = 0; i < order.items.length; i++) ...[
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.secondaryTint,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusSm + 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.pets_rounded,
                                    color: AppColors.primaryCta,
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        order.items[i].productName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.label.copyWith(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${order.items[i].quantity} x ${order.items[i].formattedUnitPrice}',
                                        style: AppTypography.captionSmall
                                            .copyWith(
                                          color: AppColors.mutedText,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  order.items[i].formattedLineTotal,
                                  style: AppTypography.label.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            if (i < order.items.length - 1)
                              const SizedBox(height: 12),
                          ],
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1, color: AppColors.divider),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total (+ Ongkir ${order.formattedShippingCost})',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.mutedText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                order.formattedTotal,
                                style: AppTypography.title.copyWith(
                                  fontSize: 17,
                                  color: AppColors.primaryCta,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Kartu Kurir & Nomor Resi
                    AdminSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.local_shipping_outlined,
                                size: 19,
                                color: AppColors.primaryCta,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Kurir & Nomor Resi (${order.courierName})',
                                  style: AppTypography.bodySemiBold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            height: AppSpacing.inputHeight,
                            decoration: BoxDecoration(
                              color: AppColors.canvas,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusMd,
                              ),
                              border: Border.all(
                                color: AppColors.inputBorder,
                                width: 1.2,
                              ),
                            ),
                            child: TextField(
                              controller: _trackingController,
                              style: AppTypography.bodyMd,
                              cursorColor: AppColors.primaryCta,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                hintText: 'Contoh: JNE-008912345882',
                                hintStyle: AppTypography.bodyMd.copyWith(
                                  color: AppColors.mutedText,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                12,
                AppSpacing.screenHorizontal,
                14,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.warmBorder)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: HakandoTapScale(
                        pressedScale: 0.97,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.adminChatRoom,
                          arguments: AdminChatRoomArguments(
                            threadId: order.chatThreadId,
                          ),
                        ),
                        child: Container(
                          height: AppSpacing.buttonHeight,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            border: Border.all(color: AppColors.warmBorder),
                          ),
                          child: Text(
                            'Chat Pembeli',
                            style: AppTypography.buttonPrimary.copyWith(
                              fontSize: 14,
                              color: AppColors.primaryCta,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 6,
                      child: HakandoTapScale(
                        pressedScale: 0.97,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                        onTap: order.status == AdminOrderStatus.selesai
                            ? null
                            : () => _handlePrimaryAction(order),
                        child: Container(
                          height: AppSpacing.buttonHeight,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: order.status == AdminOrderStatus.selesai
                                ? AppColors.primaryCta.withValues(alpha: 0.55)
                                : AppColors.primaryCta,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                          child: Text(
                            ctaLabel,
                            style: AppTypography.buttonPrimary.copyWith(
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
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