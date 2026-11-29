import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Banner pill kepercayaan petshop di bawah kartu form login.
class PetshopTrustPill extends StatelessWidget {
  const PetshopTrustPill({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.secondaryTint,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            'assets/icons/ic_promo_paw.svg',
            width: 16,
            height: 16,
            excludeFromSemantics: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              'Khusus kebutuhan hewan peliharaan terpercaya',
              style: AppTypography.caption,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
