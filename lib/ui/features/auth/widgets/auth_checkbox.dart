import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Checkbox aksesibel untuk alur autentikasi dengan target sentuh 48 × 48 dp,
/// indikator fokus keyboard kontras tinggi, serta dukungan error inline.
class AuthCheckbox extends StatefulWidget {
  const AuthCheckbox({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
    this.focusNode,
    this.errorText,
    this.expandLabel = false,
    this.labelStyle,
  });

  final bool value;
  final String label;
  final VoidCallback onChanged;
  final FocusNode? focusNode;
  final String? errorText;
  final bool expandLabel;
  final TextStyle? labelStyle;

  @override
  State<AuthCheckbox> createState() => _AuthCheckboxState();
}

class _AuthCheckboxState extends State<AuthCheckbox> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final labelWidget = Text(
      widget.label,
      style: widget.labelStyle ??
          AppTypography.label.copyWith(color: AppColors.mutedText),
    );

    Widget rowContent = InkWell(
      focusNode: widget.focusNode,
      onTap: widget.onChanged,
      onFocusChange: (focused) {
        if (_isFocused != focused) {
          setState(() => _isFocused = focused);
        }
      },
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      focusColor: AppColors.ink.withValues(alpha: 0.08),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSpacing.minTouchTarget,
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize:
                  widget.expandLabel ? MainAxisSize.max : MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 140),
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: widget.value ? AppColors.primaryCta : AppColors.canvas,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
                    border: Border.all(
                      color: hasError
                          ? AppColors.danger
                          : (widget.value
                              ? AppColors.primaryCta
                              : AppColors.inputBorder),
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: widget.value
                      ? SvgPicture.asset(
                          'assets/icons/ic_check.svg',
                          width: 12,
                          height: 12,
                          excludeFromSemantics: true,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.sm),
                if (widget.expandLabel)
                  Expanded(child: labelWidget)
                else
                  labelWidget,
              ],
            ),
          ),
        ),
      ),
    );

    if (_isFocused) {
      rowContent = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          border: Border.all(color: AppColors.ink, width: 2.5),
        ),
        child: rowContent,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          checked: widget.value,
          label: widget.label,
          child: rowContent,
        ),
        if (widget.errorText != null)
          Semantics(
            container: true,
            liveRegion: true,
            child: hasError
                ? Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      widget.errorText!,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
