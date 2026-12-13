import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Navigasi bawah 5 tab khusus Admin Hakando (A01-A05).
class AdminBottomNav extends StatelessWidget {
  const AdminBottomNav({
    super.key,
    required this.currentIndex,
  });

  final int currentIndex;

  static const _tabs = [
    (label: 'Beranda', icon: Icons.home_outlined, route: AppRoutes.adminHome),
    (
      label: 'Produk',
      icon: Icons.inventory_2_outlined,
      route: AppRoutes.adminProducts,
    ),
    (
      label: 'Kategori',
      icon: Icons.grid_view_rounded,
      route: AppRoutes.adminCategories,
    ),
    (
      label: 'Pesanan',
      icon: Icons.receipt_long_outlined,
      route: AppRoutes.adminOrders,
    ),
    (
      label: 'Profil',
      icon: Icons.person_outline_rounded,
      route: AppRoutes.adminProfile,
    ),
  ];

  void _navigateToTab(BuildContext context, int index) {
    if (index == currentIndex) return;
    Navigator.of(context).pushReplacementNamed(_tabs[index].route);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.warmBorder, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.bottomNavShadow,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: List.generate(_tabs.length, (index) {
              final tab = _tabs[index];
              final isSelected = index == currentIndex;
              final fgColor =
                  isSelected ? AppColors.primaryCta : AppColors.mutedText;

              return Expanded(
                child: HakandoTapScale(
                  pressedScale: 0.94,
                  semanticLabel:
                      '${tab.label}, tab ${index + 1} dari ${_tabs.length}',
                  isSelected: isSelected,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  onTap: () => _navigateToTab(context, index),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: disableAnimations
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.secondaryTint
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusFull,
                            ),
                          ),
                          child: Icon(tab.icon, size: 21, color: fgColor),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          tab.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.captionSmall.copyWith(
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: fgColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}