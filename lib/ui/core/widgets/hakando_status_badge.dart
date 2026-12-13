import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Status pesanan yang didukung oleh [HakandoStatusBadge].
enum HakandoOrderStatus {
  belumBayar,
  dikemas,
  dikirim,
  selesai,
}

/// Badge status pesanan sesuai standar kontras WCAG AA Hakando.
class HakandoStatusBadge extends StatelessWidget {
  const HakandoStatusBadge({
    super.key,
    required this.status,
  });

  final HakandoOrderStatus status;

  (String label, Color bgColor, Color fgColor) get _palette {
    return switch (status) {
      HakandoOrderStatus.belumBayar => (
          'Belum Bayar',
          AppColors.dangerTint,
          AppColors.dangerDark,
        ),
      HakandoOrderStatus.dikemas => (
          'Dikemas',
          AppColors.secondaryTint,
          AppColors.primaryDark,
        ),
      HakandoOrderStatus.dikirim => (
          'Dikirim',
          AppColors.secondaryTint,
          AppColors.primaryCta,
        ),
      HakandoOrderStatus.selesai => (
          'Selesai',
          AppColors.successTint,
          AppColors.successDark,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (label, bgColor, fgColor) = _palette;

    return Semantics(
      label: 'Status pesanan: $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: fgColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.captionSmall.copyWith(color: fgColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
