import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Pembungkus sentuh bergaya fluid interface dengan respons skala instan
/// saat ditekan, fokus keyboard, umpan balik haptik, dan dukungan reduced-motion.
class HakandoTapScale extends StatefulWidget {
  const HakandoTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.enableHaptics = true,
    this.borderRadius,
    this.semanticLabel,
    this.semanticHint,
    this.isSelected,
    this.isChecked,
    this.includeButtonSemantics = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptics;
  final BorderRadius? borderRadius;
  final String? semanticLabel;
  final String? semanticHint;
  final bool? isSelected;
  final bool? isChecked;
  final bool includeButtonSemantics;

  @override
  State<HakandoTapScale> createState() => _HakandoTapScaleState();
}

class _HakandoTapScaleState extends State<HakandoTapScale> {
  bool _isPressed = false;
  bool _isFocused = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  void _triggerTap() {
    if (widget.onTap == null) return;
    if (widget.enableHaptics) {
      HapticFeedback.selectionClick();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isEnabled = widget.onTap != null;

    Widget content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: isEnabled ? (_) => _setPressed(true) : null,
      onTapUp: isEnabled ? (_) => _setPressed(false) : null,
      onTapCancel: isEnabled ? () => _setPressed(false) : null,
      onTap: isEnabled ? _triggerTap : null,
      child: widget.child,
    );

    if (_isFocused && isEnabled) {
      content = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius ?? BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.ink,
            width: 2.5,
          ),
        ),
        child: content,
      );
    }

    if (!disableAnimations) {
      content = AnimatedScale(
        scale: _isPressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: content,
      );
    }

    content = FocusableActionDetector(
      enabled: isEnabled,
      mouseCursor:
          isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _triggerTap();
            return null;
          },
        ),
        ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
          onInvoke: (_) {
            _triggerTap();
            return null;
          },
        ),
      },
      onShowFocusHighlight: (focused) {
        if (_isFocused != focused) {
          setState(() => _isFocused = focused);
        }
      },
      child: content,
    );

    if (widget.includeButtonSemantics) {
      content = Semantics(
        button: widget.isChecked == null,
        checked: widget.isChecked,
        enabled: isEnabled,
        selected: widget.isSelected,
        label: widget.semanticLabel,
        hint: widget.semanticHint,
        excludeSemantics: widget.semanticLabel != null,
        onTap: isEnabled ? _triggerTap : null,
        child: content,
      );
    }

    if (widget.borderRadius != null) {
      return ClipRRect(
        borderRadius: widget.borderRadius!,
        child: content,
      );
    }
    return content;
  }
}
