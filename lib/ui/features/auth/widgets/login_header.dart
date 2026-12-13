import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_logo.dart';

/// Header layar masuk: identitas mini Hakando, tag Petshop, judul, dan subjudul.
class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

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
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(
                  color: AppColors.warmBorder,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: const HakandoLogo(
                size: 40,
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
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            'Selamat Datang Kembali!',
            style: AppTypography.h1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Masuk untuk belanja makanan, mainan, dan kebutuhan hewan kesayanganmu.',
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.mutedText,
          ),
        ),
      ],
    );
  }
}
