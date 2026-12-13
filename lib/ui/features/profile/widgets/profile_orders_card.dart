import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

class ProfileOrdersCard extends StatelessWidget {
  const ProfileOrdersCard({
    super.key,
    required this.onViewAllTap,
    required this.onStatusTap,
    this.isLocked = false,
  });

  final VoidCallback onViewAllTap;
  final ValueChanged<String> onStatusTap;
  final bool isLocked;

  static const _statuses = [
    (label: 'Belum Bayar', icon: Icons.account_balance_wallet_outlined),
    (label: 'Dikemas', icon: Icons.inventory_2_outlined),
    (label: 'Dikirim', icon: Icons.local_shipping_outlined),
    (label: 'Ulasan', icon: Icons.star_border_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        18,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.warmBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Pesanan Saya',
                  maxLines: isLargeText ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: HakandoTapScale(
                  pressedScale: 0.94,
                  semanticLabel: 'Lihat semua pesanan',
                  semanticHint:
                      isLocked ? 'Terkunci saat mode offline' : null,
                  borderRadius: BorderRadius.circular(AppSpacing.sm),
                  onTap: onViewAllTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.minTouchTarget,
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    child: Center(
                      widthFactor: 1.0,
                      heightFactor: 1.0,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Lihat Semua',
                                maxLines: isLargeText ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.label.copyWith(
                                  color: isLocked
                                      ? AppColors.mutedText
                                      : AppColors.primaryCta,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              isLocked
                                  ? Icons.lock_outline_rounded
                                  : Icons.chevron_right_rounded,
                              size: isLocked ? 15 : 18,
                              color: isLocked
                                  ? AppColors.mutedText
                                  : AppColors.primaryCta,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (isLargeText)
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _OrderStatusTile(
                        label: _statuses[0].label,
                        icon: _statuses[0].icon,
                        isLocked: isLocked,
                        onTap: () => onStatusTap(_statuses[0].label),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _OrderStatusTile(
                        label: _statuses[1].label,
                        icon: _statuses[1].icon,
                        isLocked: isLocked,
                        onTap: () => onStatusTap(_statuses[1].label),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _OrderStatusTile(
                        label: _statuses[2].label,
                        icon: _statuses[2].icon,
                        isLocked: isLocked,
                        onTap: () => onStatusTap(_statuses[2].label),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _OrderStatusTile(
                        label: _statuses[3].label,
                        icon: _statuses[3].icon,
                        isLocked: isLocked,
                        onTap: () => onStatusTap(_statuses[3].label),
                      ),
                    ),
                  ],
                ),
              ],
            )
          else
            Row(
              children: _statuses.map((item) {
                return Expanded(
                  child: _OrderStatusTile(
                    label: item.label,
                    icon: item.icon,
                    isLocked: isLocked,
                    onTap: () => onStatusTap(item.label),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _OrderStatusTile extends StatelessWidget {
  const _OrderStatusTile({
    required this.label,
    required this.icon,
    required this.isLocked,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isLocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HakandoTapScale(
      pressedScale: 0.94,
      semanticLabel: label,
      semanticHint: isLocked ? 'Terkunci saat mode offline' : null,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isLocked
                          ? AppColors.divider
                          : AppColors.secondaryTint,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Icon(
                      icon,
                      size: 22,
                      color: isLocked
                          ? AppColors.mutedText
                          : AppColors.primaryCta,
                    ),
                  ),
                  if (isLocked)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.warmBorder),
                        ),
                        child: const Icon(
                          Icons.lock_outline_rounded,
                          size: 11,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
