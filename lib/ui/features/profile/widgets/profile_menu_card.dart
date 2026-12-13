import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

class ProfileMenuItemData {
  const ProfileMenuItemData({
    required this.title,
    required this.icon,
    required this.onTap,
    this.isDanger = false,
    this.isLocked = false,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDanger;
  final bool isLocked;
}

/// Kartu daftar menu akun dan aksi keluar pada layar Profil.
class ProfileMenuCard extends StatelessWidget {
  const ProfileMenuCard({
    super.key,
    required this.items,
  });

  final List<ProfileMenuItemData> items;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              _MenuTile(item: items[i]),
              if (i < items.length - 1)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.divider,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item});

  final ProfileMenuItemData item;

  @override
  Widget build(BuildContext context) {
    final iconBg = item.isDanger
        ? AppColors.dangerTint
        : (item.isLocked ? AppColors.divider : AppColors.secondaryTint);
    final iconColor = item.isDanger
        ? AppColors.dangerDark
        : (item.isLocked ? AppColors.mutedText : AppColors.primaryCta);
    final textColor = item.isDanger
        ? AppColors.danger
        : (item.isLocked ? AppColors.mutedText : AppColors.ink);
    final trailingIcon = item.isLocked
        ? Icons.lock_outline_rounded
        : Icons.chevron_right_rounded;
    final trailingColor = item.isDanger
        ? AppColors.danger
        : AppColors.mutedText;

    return HakandoTapScale(
      pressedScale: 0.985,
      semanticLabel: item.title,
      semanticHint: item.isLocked ? 'Terkunci saat mode offline' : null,
      onTap: item.onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 13,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 1),
                ),
                child: Icon(item.icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  item.title,
                  style: AppTypography.bodyMd.copyWith(
                    fontWeight: FontWeight.w500,
                    color: textColor,
                  ),
                ),
              ),
              Icon(
                trailingIcon,
                size: item.isLocked ? 18 : 21,
                color: trailingColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
