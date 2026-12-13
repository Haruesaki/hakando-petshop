import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'hakando_tap_scale.dart';

/// Bottom navigation bar resmi Hakando dengan 4 tab utama:
/// Beranda, Mall, Pesanan, dan Profil.
class HakandoBottomNav extends StatelessWidget {
  const HakandoBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.lockedIndices = const {},
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Indeks tab yang sedang terkunci (mis. saat mode offline di Profil).
  final Set<int> lockedIndices;

  static const _items = [
    (label: 'Beranda', iconAsset: 'assets/icons/ic_nav_home.svg'),
    (label: 'Mall', iconAsset: 'assets/icons/ic_nav_mall.svg'),
    (label: 'Pesanan', iconAsset: 'assets/icons/ic_nav_orders.svg'),
    (label: 'Profil', iconAsset: 'assets/icons/ic_nav_profile.svg'),
  ];

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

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
          padding: EdgeInsets.symmetric(
            horizontal: isLargeText ? 4 : 12,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final isSelected = index == currentIndex;
              final isLocked = lockedIndices.contains(index);

              final iconColor = isSelected
                  ? AppColors.primaryCta
                  : AppColors.mutedText;

              return Expanded(
                child: HakandoTapScale(
                  pressedScale: 0.94,
                  semanticLabel:
                      '${item.label}, tab ${index + 1} dari ${_items.length}',
                  semanticHint: isLocked ? 'Terkunci saat mode offline' : null,
                  isSelected: isSelected,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  onTap: () => onTap(index),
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
                              : const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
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
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              SvgPicture.asset(
                                item.iconAsset,
                                width: 20,
                                height: 20,
                                colorFilter: ColorFilter.mode(
                                  iconColor,
                                  BlendMode.srcIn,
                                ),
                              ),
                              if (isLocked)
                                Positioned(
                                  right: -6,
                                  top: -4,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.warmBorder,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 9,
                                      color: AppColors.mutedText,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          item.label,
                          textAlign: TextAlign.center,
                          maxLines: isLargeText ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: (isSelected
                                  ? AppTypography.caption
                                  : AppTypography.captionSmall)
                              .copyWith(
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected
                                ? AppColors.primaryCta
                                : AppColors.mutedText,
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
