import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class ProfileMenuItemData {
  const ProfileMenuItemData({
    required this.title,
    required this.icon,
    required this.onTap,
    this.isDanger = false,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDanger;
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
    final iconBg =
        item.isDanger ? AppColors.dangerTint : AppColors.secondaryTint;
    final iconColor = item.isDanger ? AppColors.danger : AppColors.primaryCta;
    final textColor = item.isDanger ? AppColors.danger : AppColors.ink;
    final chevronColor = item.isDanger ? AppColors.danger : AppColors.mutedText;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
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
                Icons.chevron_right_rounded,
                size: 21,
                color: chevronColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}