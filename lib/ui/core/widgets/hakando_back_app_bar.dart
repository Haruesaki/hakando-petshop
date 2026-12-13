import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'hakando_tap_scale.dart';

/// AppBar sub-halaman dengan tombol kembali 48 × 48 dp, judul,
/// dan daftar aksi kanan opsional.
class HakandoBackAppBar extends StatelessWidget {
  const HakandoBackAppBar({
    super.key,
    required this.title,
    this.onBackTap,
    this.backSemanticLabel = 'Kembali',
    this.actions = const [],
  });

  final String title;
  final VoidCallback? onBackTap;
  final String backSemanticLabel;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final handleBack = onBackTap ?? () => Navigator.of(context).maybePop();

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Tooltip(
            excludeFromSemantics: true,
            message: backSemanticLabel,
            child: HakandoTapScale(
              pressedScale: 0.92,
              semanticLabel: backSemanticLabel,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              onTap: handleBack,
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
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.h2,
              ),
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            ...actions,
          ],
        ],
      ),
    );
  }
}
