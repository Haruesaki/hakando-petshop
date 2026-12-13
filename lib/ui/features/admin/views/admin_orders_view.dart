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
import '../widgets/admin_bottom_nav.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A04 - Kelola Pesanan Admin Hakando.
class AdminOrdersView extends StatefulWidget {
  const AdminOrdersView({super.key, this.viewModel});

  final AdminOrdersViewModel? viewModel;

  @override
  State<AdminOrdersView> createState() => _AdminOrdersViewState();
}

class _AdminOrdersViewState extends State<AdminOrdersView> {
  late final AdminOrdersViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminOrdersViewModel();
  }

  @override
  void dispose() {
    if (_ownsViewModel) _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final orders = _viewModel.filteredOrders;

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
                      14,
                    ),
                    child: Row(
                      children: [
                        Text('Pesanan', style: AppTypography.h1),
                        const Spacer(),
                        AdminHeaderIconButton(
                          icon: Icons.chat_bubble_outline_rounded,
                          tooltip: 'Chat Pembeli',
                          badgeCount: _viewModel.unreadChatCount,
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.adminChats),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AdminHeaderIconButton(
                          icon: Icons.notifications_none_rounded,
                          tooltip: 'Notifikasi Toko',
                          badgeCount: _viewModel.unreadNotificationCount,
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.adminNotifications),
                        ),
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
                          label: 'Semua',
                          isSelected: _viewModel.selectedStatus == null,
                          onTap: () => _viewModel.selectStatus(null),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Menunggu (${_viewModel.pendingCount})',
                          isSelected: _viewModel.selectedStatus ==
                              AdminOrderStatus.menunggu,
                          onTap: () =>
                              _viewModel.selectStatus(AdminOrderStatus.menunggu),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Dikemas (${_viewModel.packingCount})',
                          isSelected: _viewModel.selectedStatus ==
                              AdminOrderStatus.dikemas,
                          onTap: () =>
                              _viewModel.selectStatus(AdminOrderStatus.dikemas),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Dikirim',
                          isSelected: _viewModel.selectedStatus ==
                              AdminOrderStatus.dikirim,
                          onTap: () =>
                              _viewModel.selectStatus(AdminOrderStatus.dikirim),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Selesai',
                          isSelected: _viewModel.selectedStatus ==
                              AdminOrderStatus.selesai,
                          onTap: () =>
                              _viewModel.selectStatus(AdminOrderStatus.selesai),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenHorizontal,
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        AdminPillBadge(
                          label:
                              'Perlu Konfirmasi: ${_viewModel.pendingCount}',
                          backgroundColor: AppColors.dangerTint,
                          foregroundColor: AppColors.dangerDark,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                        ),
                        AdminPillBadge(
                          label: 'Siap Dikirim: ${_viewModel.packingCount}',
                          backgroundColor: AppColors.secondaryTint,
                          foregroundColor: AppColors.primaryCta,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: orders.isEmpty
                        ? Center(
                            child: Text(
                              'Belum ada pesanan pada status ini.',
                              style: AppTypography.bodyMd.copyWith(
                                color: AppColors.mutedText,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.screenHorizontal,
                              2,
                              AppSpacing.screenHorizontal,
                              AppSpacing.lg,
                            ),
                            itemCount: orders.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              final order = orders[index];
                              return _AdminOrderCard(
                                order: order,
                                onChatTap: () => Navigator.of(context).pushNamed(
                                  AppRoutes.adminChatRoom,
                                  arguments: AdminChatRoomArguments(
                                    threadId: order.chatThreadId,
                                  ),
                                ),
                                onOpenDetail: () =>
                                    Navigator.of(context).pushNamed(
                                  AppRoutes.adminOrderDetail,
                                  arguments: AdminOrderDetailArguments(
                                    orderId: order.id,
                                  ),
                                ),
                                onConfirmTap: () {
                                  _viewModel.confirmOrder(order.id);
                                  showAdminSnackBar(
                                    context,
                                    'Pesanan ${order.id} dikonfirmasi & siap dikemas.',
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: const AdminBottomNav(currentIndex: 3),
          );
        },
      ),
    );
  }
}

class _AdminOrderCard extends StatelessWidget {
  const _AdminOrderCard({
    required this.order,
    required this.onChatTap,
    required this.onOpenDetail,
    required this.onConfirmTap,
  });

  final AdminOrder order;
  final VoidCallback onChatTap;
  final VoidCallback onOpenDetail;
  final VoidCallback onConfirmTap;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg) = switch (order.status) {
      AdminOrderStatus.menunggu => (AppColors.dangerTint, AppColors.dangerDark),
      AdminOrderStatus.dikemas =>
        (AppColors.secondaryTint, AppColors.primaryDark),
      AdminOrderStatus.dikirim =>
        (AppColors.secondaryTint, AppColors.primaryCta),
      AdminOrderStatus.selesai =>
        (AppColors.successTint, AppColors.successDark),
    };

    final bool isSolidAction = order.status == AdminOrderStatus.dikemas ||
        order.status == AdminOrderStatus.menunggu;

    final String primaryLabel = switch (order.status) {
      AdminOrderStatus.dikemas => 'Kirim Pesanan',
      AdminOrderStatus.menunggu => 'Konfirmasi',
      AdminOrderStatus.dikirim || AdminOrderStatus.selesai => 'Lihat Detail',
    };

    final VoidCallback primaryTap = switch (order.status) {
      AdminOrderStatus.menunggu => onConfirmTap,
      _ => onOpenDetail,
    };

    return AdminSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order.id} • ${order.timeLabel}',
                  style: AppTypography.label.copyWith(fontSize: 13.5),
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
          const SizedBox(height: 12),
          InkWell(
            onTap: onOpenDetail,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryTint,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: const Icon(
                    Icons.pets_rounded,
                    color: AppColors.primaryCta,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${order.buyerName} • ${order.paymentSubtitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.captionSmall.copyWith(
                          color: AppColors.mutedText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.summaryProductTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySemiBold,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Total: ${order.formattedTotal}',
                        style: AppTypography.label.copyWith(
                          color: AppColors.primaryCta,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: HakandoTapScale(
                  pressedScale: 0.97,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
                  onTap: onChatTap,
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
                      'Chat Pembeli',
                      style: AppTypography.label.copyWith(
                        color: AppColors.primaryCta,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HakandoTapScale(
                  pressedScale: 0.97,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
                  onTap: primaryTap,
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSolidAction
                          ? AppColors.primaryCta
                          : AppColors.secondaryTint,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm + 2),
                    ),
                    child: Text(
                      primaryLabel,
                      style: AppTypography.label.copyWith(
                        color: isSolidAction
                            ? AppColors.onCta
                            : AppColors.primaryCta,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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