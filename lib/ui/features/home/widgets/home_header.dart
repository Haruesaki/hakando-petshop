import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tab_app_bar.dart';

/// Header layar 05 - Beranda dengan avatar inisial, sapaan,
/// serta tombol aksi Chat dan Keranjang.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.greetingName,
    required this.userInitials,
    required this.petSubtitle,
    required this.hasUnreadChat,
    required this.cartCount,
    required this.onChatTap,
    required this.onCartTap,
  });

  final String greetingName;
  final String userInitials;
  final String petSubtitle;
  final bool hasUnreadChat;
  final int cartCount;
  final VoidCallback onChatTap;
  final VoidCallback onCartTap;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: isLargeText ? 52 : 42,
            height: isLargeText ? 52 : 42,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.secondaryTint,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.warmBorder),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                userInitials,
                style: AppTypography.title.copyWith(color: AppColors.primaryDark),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Halo, $greetingName!',
                  maxLines: isLargeText ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.h2,
                ),
              ),
              Text(
                petSubtitle,
                maxLines: isLargeText ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: AppColors.mutedText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        HakandoCircleActionButton(
          iconAsset: 'assets/icons/ic_chat.svg',
          tooltip: 'Chat',
          semanticLabel:
              hasUnreadChat ? 'Chat, ada pesan belum dibaca' : 'Chat',
          showDot: hasUnreadChat,
          onTap: onChatTap,
        ),
        const SizedBox(width: AppSpacing.xs),
        HakandoCircleActionButton(
          iconAsset: 'assets/icons/ic_cart.svg',
          tooltip: 'Keranjang',
          semanticLabel:
              cartCount > 0 ? 'Keranjang, $cartCount barang' : 'Keranjang',
          badgeCount: cartCount,
          onTap: onCartTap,
        ),
      ],
    );
  }
}
