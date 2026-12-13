import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_logo.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Header layar daftar: tombol kembali, identitas mini Hakando, tag Petshop,
/// judul, dan subjudul.
class RegisterHeader extends StatelessWidget {
  const RegisterHeader({
    super.key,
    required this.onBackTap,
  });

  final VoidCallback onBackTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            Tooltip(
              excludeFromSemantics: true,
              message: 'Kembali',
              child: HakandoTapScale(
                pressedScale: 0.92,
                semanticLabel: 'Kembali',
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                onTap: onBackTap,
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
                          'assets/icons/ic_arrow_left.svg',
                          width: 18,
                          height: 18,
                          excludeFromSemantics: true,
                          colorFilter: const ColorFilter.mode(
                            AppColors.ink,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                border: Border.all(color: AppColors.warmBorder),
              ),
              alignment: Alignment.center,
              child: const HakandoLogo(
                size: 28,
                excludeFromSemantics: true,
              ),
            ),
            MergeSemantics(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Text(
                    'Hakando',
                    style: AppTypography.h2,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondaryTint,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusFull),
                    ),
                    child: Text(
                      'Petshop',
                      style: AppTypography.captionSmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          header: true,
          child: Text(
            'Buat Akun Baru',
            style: AppTypography.h1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Daftar untuk belanja kebutuhan hewan kesayanganmu.',
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.mutedText,
          ),
        ),
      ],
    );
  }
}
