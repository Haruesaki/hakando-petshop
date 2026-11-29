import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class ProfileOrdersCard extends StatelessWidget {
  const ProfileOrdersCard({
    super.key,
    required this.onViewAllTap,
    required this.onStatusTap,
  });

  final VoidCallback onViewAllTap;
  final ValueChanged<String> onStatusTap;

  static const _statuses = [
    (label: 'Belum Bayar', icon: Icons.account_balance_wallet_outlined),
    (label: 'Dikemas', icon: Icons.inventory_2_outlined),
    (label: 'Dikirim', icon: Icons.local_shipping_outlined),
    (label: 'Ulasan', icon: Icons.star_border_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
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
              Text('Pesanan Saya', style: AppTypography.title),
              InkWell(
                onTap: onViewAllTap,
                borderRadius: BorderRadius.circular(AppSpacing.sm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    children: [
                      Text(
                        'Lihat Semua',
                        style: AppTypography.label.copyWith(
                          color: AppColors.primaryCta,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.primaryCta,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: _statuses.map((item) {
              return Expanded(
                child: InkWell(
                  onTap: () => onStatusTap(item.label),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.secondaryTint,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusMd,
                            ),
                          ),
                          child: Icon(
                            item.icon,
                            size: 22,
                            color: AppColors.primaryCta,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          item.label,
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
            }).toList(),
          ),
        ],
      ),
    );
  }
}