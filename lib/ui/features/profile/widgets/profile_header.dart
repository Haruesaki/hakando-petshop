import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.hasUnreadNotification,
    required this.onNotificationTap,
    required this.onCartTap,
  });

  final bool hasUnreadNotification;
  final VoidCallback onNotificationTap;
  final VoidCallback onCartTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              'Profil',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.h1,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _CircleActionButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifikasi',
          semanticLabel: hasUnreadNotification
              ? 'Notifikasi, ada pesan belum dibaca'
              : 'Notifikasi',
          showDot: hasUnreadNotification,
          onTap: onNotificationTap,
        ),
        const SizedBox(width: AppSpacing.xs),
        _CircleActionButton(
          icon: Icons.shopping_cart_outlined,
          tooltip: 'Keranjang',
          semanticLabel: 'Keranjang',
          onTap: onCartTap,
        ),
      ],
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.tooltip,
    required this.semanticLabel,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final String tooltip;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      excludeFromSemantics: true,
      message: tooltip,
      child: HakandoTapScale(
        pressedScale: 0.92,
        semanticLabel: semanticLabel,
        onTap: onTap,
        child: SizedBox(
          width: AppSpacing.minTouchTarget,
          height: AppSpacing.minTouchTarget,
          child: Center(
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.warmBorder),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, size: 22, color: AppColors.ink),
                  if (showDot)
                    Positioned(
                      top: 9,
                      right: 10,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryCta,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
