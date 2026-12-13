import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Banner informasi mode offline pada layar Profil ketika verifikasi server
/// tertunda karena koneksi terputus.
class ProfileOfflineBanner extends StatelessWidget {
  const ProfileOfflineBanner({
    super.key,
    required this.isVerifying,
    required this.onRetryTap,
  });

  final bool isVerifying;
  final VoidCallback onRetryTap;

  @override
  Widget build(BuildContext context) {
    final buttonLabel =
        isVerifying ? 'Memverifikasi Koneksi...' : 'Verifikasi Ulang';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.secondaryTint,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.warmBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      border: Border.all(color: AppColors.warmBorder),
                    ),
                    child: const Icon(
                      Icons.wifi_off_rounded,
                      size: 18,
                      color: AppColors.primaryCta,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mode Offline • Akses Terbatas',
                        style: AppTypography.label.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Menampilkan profil tersimpan. Token akan diverifikasi otomatis saat kembali online.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.mutedText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          HakandoTapScale(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            enableHaptics: false,
            semanticLabel: buttonLabel,
            onTap: isVerifying
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onRetryTap();
                  },
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isVerifying
                    ? AppColors.primaryDark
                    : AppColors.primaryCta,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isVerifying) ...[
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.onCta,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ] else ...[
                        const Icon(
                          Icons.sync_rounded,
                          size: 18,
                          color: AppColors.onCta,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          buttonLabel,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            color: AppColors.onCta,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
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
