import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'hakando_tap_scale.dart';

/// AppBar utama untuk layar tab (Beranda, Mall, Pesanan, Profil)
/// dengan judul serta tombol aksi Chat dan Keranjang.
class HakandoTabAppBar extends StatelessWidget {
  const HakandoTabAppBar({
    super.key,
    required this.title,
    required this.onChatTap,
    required this.onCartTap,
    this.hasUnreadChat = false,
    this.cartCount = 0,
    this.isLocked = false,
    this.titleStyle,
  });

  final String title;
  final VoidCallback onChatTap;
  final VoidCallback onCartTap;
  final bool hasUnreadChat;
  final int cartCount;
  final bool isLocked;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final chatLabel = isLocked
        ? 'Chat'
        : (hasUnreadChat ? 'Chat, ada pesan belum dibaca' : 'Chat');
    final cartLabel = isLocked
        ? 'Keranjang'
        : (cartCount > 0 ? 'Keranjang, $cartCount barang' : 'Keranjang');
    final lockedHint = isLocked ? 'Terkunci saat mode offline' : null;

    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: isLargeText ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: titleStyle ?? AppTypography.h1,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        HakandoCircleActionButton(
          iconAsset: 'assets/icons/ic_chat.svg',
          tooltip: 'Chat',
          semanticLabel: chatLabel,
          semanticHint: lockedHint,
          showDot: !isLocked && hasUnreadChat,
          isLocked: isLocked,
          onTap: onChatTap,
        ),
        const SizedBox(width: AppSpacing.xs),
        HakandoCircleActionButton(
          iconAsset: 'assets/icons/ic_cart.svg',
          tooltip: 'Keranjang',
          semanticLabel: cartLabel,
          semanticHint: lockedHint,
          badgeCount: isLocked ? 0 : cartCount,
          isLocked: isLocked,
          onTap: onCartTap,
        ),
      ],
    );
  }
}

/// Tombol aksi lingkaran 38 × 38 dp dengan area sentuh minimal 48 × 48 dp,
/// dukungan dot unread, badge jumlah, dan status terkunci offline.
class HakandoCircleActionButton extends StatelessWidget {
  const HakandoCircleActionButton({
    super.key,
    required this.iconAsset,
    required this.tooltip,
    required this.semanticLabel,
    required this.onTap,
    this.semanticHint,
    this.showDot = false,
    this.badgeCount = 0,
    this.isLocked = false,
    this.iconColor,
  });

  final String iconAsset;
  final String tooltip;
  final String semanticLabel;
  final String? semanticHint;
  final VoidCallback onTap;
  final bool showDot;
  final int badgeCount;
  final bool isLocked;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final countText = badgeCount > 99 ? '99+' : '$badgeCount';

    return Tooltip(
      excludeFromSemantics: true,
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          HakandoTapScale(
            pressedScale: 0.92,
            semanticLabel: semanticLabel,
            semanticHint: semanticHint,
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            onTap: onTap,
            child: SizedBox(
              width: AppSpacing.minTouchTarget,
              height: AppSpacing.minTouchTarget,
              child: Center(
                child: Container(
                  width: 38,
                  height: 38,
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
                  child: Center(
                    child: SvgPicture.asset(
                      iconAsset,
                      width: 18,
                      height: 18,
                      excludeFromSemantics: true,
                      colorFilter: ColorFilter.mode(
                        isLocked
                            ? AppColors.mutedText
                            : (iconColor ?? AppColors.ink),
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (isLocked)
            Positioned(
              top: 2,
              right: 2,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.warmBorder),
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      size: 10,
                      color: AppColors.mutedText,
                    ),
                  ),
                ),
              ),
            )
          else if (badgeCount > 0)
            Positioned(
              top: 0,
              right: 0,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 16,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryCta,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusFull,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        countText,
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: AppTypography.captionSmall.copyWith(
                          fontSize: 10,
                          color: AppColors.onCta,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else if (showDot)
            Positioned(
              top: 5,
              right: 5,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.surface,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
