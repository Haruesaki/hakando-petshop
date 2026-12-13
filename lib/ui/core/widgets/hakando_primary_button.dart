import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Tombol utama Hakando dengan kontras WCAG AA dan umpan balik sentuh instan.
class HakandoPrimaryButton extends StatefulWidget {
  const HakandoPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  State<HakandoPrimaryButton> createState() => _HakandoPrimaryButtonState();
}

class _HakandoPrimaryButtonState extends State<HakandoPrimaryButton> {
  bool _isPressed = false;
  bool _isFocused = false;

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  void _setPressed(bool value) {
    if (!_isEnabled || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final backgroundColor = widget.onPressed == null
        ? AppColors.primaryCta.withValues(alpha: 0.6)
        : (widget.isLoading
            ? AppColors.primaryCta
            : (_isPressed ? AppColors.primaryCtaHover : AppColors.primaryCta));

    Widget buttonBody = Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        onTap: _isEnabled
            ? () {
                HapticFeedback.lightImpact();
                widget.onPressed?.call();
              }
            : null,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onFocusChange: (focused) {
          if (_isFocused != focused) {
            setState(() => _isFocused = focused);
          }
        },
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        focusColor: AppColors.primaryDark.withValues(alpha: 0.35),
        splashColor: AppColors.onCta.withValues(alpha: 0.14),
        highlightColor: AppColors.primaryCtaHover.withValues(alpha: 0.35),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: double.infinity,
            minHeight: AppSpacing.buttonHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 12,
            ),
            child: Center(
              heightFactor: 1.0,
              child: ExcludeSemantics(
                child: widget.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(AppColors.onCta),
                        ),
                      )
                    : Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: AppTypography.buttonPrimary,
                      ),
              ),
            ),
          ),
        ),
      ),
    );

    if (_isFocused && _isEnabled) {
      buttonBody = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: AppColors.ink, width: 2.5),
        ),
        child: buttonBody,
      );
    }

    if (!disableAnimations) {
      buttonBody = AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: buttonBody,
      );
    }

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.isLoading ? 'Memproses ${widget.label}' : widget.label,
      child: buttonBody,
    );
  }
}
