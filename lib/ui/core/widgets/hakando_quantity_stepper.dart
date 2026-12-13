import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'hakando_tap_scale.dart';

/// Kontrol pengatur jumlah barang (− 1 +) dengan visual ringkas dan area ketuk
/// aksesibel minimal 48 × 48 dp.
class HakandoQuantityStepper extends StatelessWidget {
  const HakandoQuantityStepper({
    super.key,
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
    this.minQuantity = 1,
    this.maxQuantity = 99,
  });

  final int quantity;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final int minQuantity;
  final int maxQuantity;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final canDecrement = quantity > minQuantity && onDecrement != null;
    final canIncrement = quantity < maxQuantity && onIncrement != null;

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSpacing.minTouchTarget,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: isLargeText ? 2 : AppSpacing.sm,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  border: Border.all(color: AppColors.warmBorder),
                ),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepperButton(
                symbol: '−',
                semanticLabel: 'Kurangi jumlah',
                color: canDecrement ? AppColors.mutedText : AppColors.inputBorder,
                onTap: canDecrement ? onDecrement : null,
              ),
              Semantics(
                label: 'Jumlah barang $quantity',
                liveRegion: true,
                child: ExcludeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 20),
                    child: Text(
                      '$quantity',
                      textAlign: TextAlign.center,
                      style: AppTypography.label.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
              _StepperButton(
                symbol: '+',
                semanticLabel: 'Tambah jumlah',
                color:
                    canIncrement ? AppColors.primaryCta : AppColors.inputBorder,
                onTap: canIncrement ? onIncrement : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.symbol,
    required this.semanticLabel,
    required this.color,
    required this.onTap,
  });

  final String symbol;
  final String semanticLabel;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return HakandoTapScale(
      pressedScale: 0.9,
      semanticLabel: semanticLabel,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      onTap: onTap,
      child: SizedBox(
        width: AppSpacing.minTouchTarget,
        height: AppSpacing.minTouchTarget,
        child: Center(
          child: Text(
            symbol,
            style: AppTypography.bodySemiBold.copyWith(color: color),
          ),
        ),
      ),
    );
  }
}
