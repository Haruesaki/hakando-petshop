import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../domain/models/transaction_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_secondary_button.dart';
import '../../../core/widgets/hakando_status_badge.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Kartu pesanan pelanggan pada layar 07 - Pesanan.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.onActionTap,
  });

  final OrderRecord order;
  final VoidCallback onActionTap;

  HakandoOrderStatus get _badgeStatus {
    return switch (order.status) {
      OrderStatus.belumBayar => HakandoOrderStatus.belumBayar,
      OrderStatus.dikemas => HakandoOrderStatus.dikemas,
      OrderStatus.dikirim => HakandoOrderStatus.dikirim,
      OrderStatus.selesai => HakandoOrderStatus.selesai,
    };
  }

  String get _actionLabel {
    return switch (order.status) {
      OrderStatus.belumBayar => 'Bayar',
      OrderStatus.dikemas => 'Chat Seller',
      OrderStatus.dikirim => 'Lacak',
      OrderStatus.selesai => order.hasReviewed ? 'Beli Lagi' : 'Beri Ulasan',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final firstItem = order.items.first;
    final extraCount = order.items.length - 1;
    final itemSummary = extraCount > 0
        ? '${firstItem.quantity} barang • +$extraCount produk lainnya'
        : '${order.totalItemCount} barang';

    final totalCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total Belanja',
          style: AppTypography.captionSmall.copyWith(
            color: AppColors.mutedText,
          ),
        ),
        Text(
          order.formattedTotal,
          style: AppTypography.title.copyWith(color: AppColors.ink),
        ),
      ],
    );

    final actionButton = order.status == OrderStatus.belumBayar
        ? _OrderPrimaryActionButton(
            label: _actionLabel,
            semanticLabel: '$_actionLabel pesanan ${order.id}',
            onPressed: onActionTap,
          )
        : HakandoSecondaryButton(
            label: _actionLabel,
            semanticLabel: '$_actionLabel pesanan ${order.id}',
            onPressed: onActionTap,
          );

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isLargeText) ...[
            Text(
              '${order.id} • ${order.dateLabel}',
              style: AppTypography.caption.copyWith(
                color: AppColors.mutedText,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: HakandoStatusBadge(status: _badgeStatus),
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order.id} • ${order.dateLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.mutedText,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                HakandoStatusBadge(status: _badgeStatus),
              ],
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.divider),
          ),
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/ic_promo_paw.svg',
                      width: 26,
                      height: 26,
                      colorFilter: const ColorFilter.mode(
                        AppColors.primary,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      firstItem.product.name,
                      maxLines: isLargeText ? null : 2,
                      overflow:
                          isLargeText ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: AppTypography.bodySemiBold,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      itemSummary,
                      maxLines: isLargeText ? null : 2,
                      overflow:
                          isLargeText ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (isLargeText) ...[
            totalCol,
            const SizedBox(height: 10),
            actionButton,
          ] else
            Row(
              children: [
                Expanded(child: totalCol),
                const SizedBox(width: 12),
                actionButton,
              ],
            ),
        ],
      ),
    );
  }
}

class _OrderPrimaryActionButton extends StatelessWidget {
  const _OrderPrimaryActionButton({
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return HakandoTapScale(
      pressedScale: 0.96,
      semanticLabel: semanticLabel,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: () {
        HapticFeedback.lightImpact();
        onPressed();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: 96,
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primaryCta,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          child: Center(
            widthFactor: 1.0,
            heightFactor: 1.0,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(color: AppColors.onCta),
            ),
          ),
        ),
      ),
    );
  }
}
