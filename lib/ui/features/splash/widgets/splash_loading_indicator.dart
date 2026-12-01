import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Indikator proses startup 60fps tanpa relayout: 4 jejak kaki dinamis
/// dan bilah progres berbasis Transform.scale.
class SplashLoadingIndicator extends StatefulWidget {
  const SplashLoadingIndicator({
    super.key,
    required this.entranceAnimation,
    required this.ambientAnimation,
    this.statusText = 'Memverifikasi sesi Anda...',
    this.isResolving = true,
  });

  final Animation<double> entranceAnimation;
  final Animation<double> ambientAnimation;
  final String statusText;
  final bool isResolving;

  @override
  State<SplashLoadingIndicator> createState() => _SplashLoadingIndicatorState();
}

class _SplashLoadingIndicatorState extends State<SplashLoadingIndicator> {
  late Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _fadeIn = CurvedAnimation(
      parent: widget.entranceAnimation,
      curve: const Interval(0.0, 0.40, curve: Curves.easeOutCubic),
    ).drive(Tween<double>(begin: 0.65, end: 1.0));
  }

  @override
  void didUpdateWidget(covariant SplashLoadingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entranceAnimation != widget.entranceAnimation) {
      _fadeIn = CurvedAnimation(
        parent: widget.entranceAnimation,
        curve: const Interval(0.0, 0.40, curve: Curves.easeOutCubic),
      ).drive(Tween<double>(begin: 0.65, end: 1.0));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: FadeTransition(
              opacity: _fadeIn,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(4, (index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: _WalkingPaw(
                          ambientAnimation: widget.ambientAnimation,
                          phaseOffset: index * 0.78,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: 156,
                    height: 5,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryTint,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                      border: Border.all(
                        color: AppColors.warmBorder,
                        width: 0.5,
                      ),
                    ),
                    child: AnimatedBuilder(
                      animation: Listenable.merge([
                        widget.entranceAnimation,
                        widget.ambientAnimation,
                      ]),
                      builder: (context, cachedBar) {
                        final baseProgress =
                            ((widget.entranceAnimation.value - 0.10) / 0.90)
                                .clamp(0.08, 0.84);
                        final pulse = widget.isResolving
                            ? (0.06 *
                                ((math.sin(widget.ambientAnimation.value *
                                            2 *
                                            math.pi) +
                                        1) /
                                    2))
                            : 0.16;
                        final progressSweep =
                            (baseProgress + pulse).clamp(0.08, 1.0);
                        return Transform.scale(
                          alignment: Alignment.centerLeft,
                          scaleX: progressSweep,
                          child: cachedBar,
                        );
                      },
                      child: Container(
                        width: 156,
                        height: 5,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.primaryCta,
                              AppColors.primaryDark,
                            ],
                          ),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusFull),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Semantics(
            container: true,
            liveRegion: true,
            label: widget.statusText,
            child: ExcludeSemantics(
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: Text(
                  widget.statusText,
                  key: ValueKey(widget.statusText),
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.mutedText,
                    fontWeight: FontWeight.w600,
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

class _WalkingPaw extends StatelessWidget {
  const _WalkingPaw({
    required this.ambientAnimation,
    required this.phaseOffset,
  });

  final Animation<double> ambientAnimation;
  final double phaseOffset;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ambientAnimation,
      builder: (context, cachedPaw) {
        final wave =
            math.sin((ambientAnimation.value * 2 * math.pi) - phaseOffset);
        final normalized = (wave + 1) / 2;
        final lift = normalized * -5.5;
        final scale = 0.86 + (normalized * 0.24);
        final tilt = wave * 0.1;

        return Transform.translate(
          offset: Offset(0, lift),
          child: Transform.scale(
            scale: scale,
            child: Transform.rotate(
              angle: tilt,
              child: cachedPaw,
            ),
          ),
        );
      },
      child: RepaintBoundary(
        child: SvgPicture.asset(
          'assets/icons/ic_promo_paw.svg',
          width: 15,
          height: 15,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
