import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'hakando_tap_scale.dart';

/// Tombol sekunder hangat Hakando (visual 44dp dengan area ketuk minimal 48dp).
class HakandoSecondaryButton extends StatelessWidget {
  const HakandoSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.isFullWidth = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;
  final bool isFullWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;
    final backgroundColor =
        isEnabled ? AppColors.secondaryTint : AppColors.divider;
    final borderColor =
        isEnabled ? AppColors.warmBorder : AppColors.divider;
    final foregroundColor =
        isEnabled ? AppColors.primaryDark : AppColors.mutedText;

    return HakandoTapScale(
      pressedScale: 0.97,
      semanticLabel: semanticLabel ?? label,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onPressed,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth:
              isFullWidth ? double.infinity : AppSpacing.minTouchTarget,
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Center(
          widthFactor: isFullWidth ? null : 1.0,
          heightFactor: 1.0,
          child: Container(
            constraints: BoxConstraints(
              minWidth:
                  isFullWidth ? double.infinity : AppSpacing.minTouchTarget,
              minHeight: AppSpacing.buttonSecondaryHeight,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leading != null) ...[
                  ExcludeSemantics(child: leading!),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                      color: foregroundColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
