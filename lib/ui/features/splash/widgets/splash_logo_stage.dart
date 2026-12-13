import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_logo.dart';

/// Panggung utama Splash Screen: orbit halo, ripple pulse, logo utama Hakando,
/// badge Petshop, dan tagline dengan transformasi 60fps tanpa relayout.
class SplashLogoStage extends StatefulWidget {
  const SplashLogoStage({
    super.key,
    required this.entranceAnimation,
    required this.ambientAnimation,
  });

  final Animation<double> entranceAnimation;
  final Animation<double> ambientAnimation;

  @override
  State<SplashLogoStage> createState() => _SplashLogoStageState();
}

class _SplashLogoStageState extends State<SplashLogoStage> {
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _ringProgress;
  late Animation<double> _orbitFade;
  late Animation<double> _titleReveal;
  late Animation<double> _taglineReveal;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  @override
  void didUpdateWidget(covariant SplashLogoStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entranceAnimation != widget.entranceAnimation) {
      _initAnimations();
    }
  }

  void _initAnimations() {
    // Logo inti & judul langsung tampil pada Frame 0 (opacity 1.0) agar selaras
    // dengan native launch screen tanpa frame kosong.
    _logoScale = CurvedAnimation(
      parent: widget.entranceAnimation,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
    );
    _logoFade = const AlwaysStoppedAnimation<double>(1.0);
    _ringProgress = CurvedAnimation(
      parent: widget.entranceAnimation,
      curve: const Interval(0.0, 0.70, curve: Curves.easeOutCubic),
    );
    _orbitFade = CurvedAnimation(
      parent: widget.entranceAnimation,
      curve: const Interval(0.05, 0.55, curve: Curves.easeOutCubic),
    );
    _titleReveal = const AlwaysStoppedAnimation<double>(1.0);
    _taglineReveal = CurvedAnimation(
      parent: widget.entranceAnimation,
      curve: const Interval(0.12, 0.68, curve: Curves.easeOutCubic),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 212,
            height: 212,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(212, 212),
                  painter: _OrbitAndPulsePainter(
                    ringProgress: _ringProgress,
                    orbitFade: _orbitFade,
                    ambientAnimation: widget.ambientAnimation,
                  ),
                ),
                FadeTransition(
                  opacity: _logoFade,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      _logoScale,
                      _logoFade,
                      widget.ambientAnimation,
                    ]),
                    builder: (context, cachedLogoCard) {
                      final floatOffset =
                          math.sin(widget.ambientAnimation.value * 2 * math.pi) *
                              3.5 *
                              _logoFade.value;
                      final scale = 0.96 + (0.04 * _logoScale.value);

                      return Transform.translate(
                        offset: Offset(0, floatOffset),
                        child: Transform.scale(
                          scale: scale,
                          child: cachedLogoCard,
                        ),
                      );
                    },
                    child: RepaintBoundary(
                      child: Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: AppColors.warmBorder,
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.cardShadow,
                              blurRadius: 24,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const HakandoLogo(size: 74),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FadeTransition(
            opacity: _titleReveal,
            child: AnimatedBuilder(
              animation: _titleReveal,
              builder: (context, cachedTitle) {
                return Transform.translate(
                  offset: Offset(0, (1.0 - _titleReveal.value) * 18.0),
                  child: cachedTitle,
                );
              },
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Hakando',
                      textAlign: TextAlign.center,
                      style: AppTypography.h1.copyWith(
                        fontSize: 34,
                        letterSpacing: -0.35,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondaryTint,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                      border: Border.all(
                        color: AppColors.warmBorder,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Petshop',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FadeTransition(
            opacity: _taglineReveal,
            child: AnimatedBuilder(
              animation: _taglineReveal,
              builder: (context, cachedTagline) {
                return Transform.translate(
                  offset: Offset(0, (1.0 - _taglineReveal.value) * 14.0),
                  child: cachedTagline,
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                ),
                child: Text(
                  'Teman Setia Kebutuhan Hewan Kesayangan',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.mutedText,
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

class _OrbitAndPulsePainter extends CustomPainter {
  _OrbitAndPulsePainter({
    required this.ringProgress,
    required this.orbitFade,
    required this.ambientAnimation,
  }) : super(
          repaint: Listenable.merge([
            ringProgress,
            orbitFade,
            ambientAnimation,
          ]),
        );

  final Animation<double> ringProgress;
  final Animation<double> orbitFade;
  final Animation<double> ambientAnimation;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // 1. Cincin ripple mengembang saat logo masuk.
    final p1 = ringProgress.value;
    if (p1 > 0.0 && p1 < 1.0) {
      _drawPulseRing(
        canvas,
        center,
        radius: 56 * (0.88 + (0.72 * p1)),
        color: AppColors.warmBorder.withValues(alpha: (1.0 - p1) * 0.9),
      );
    }

    final p2 = ((p1 - 0.16) / 0.84).clamp(0.0, 1.0);
    if (p2 > 0.0 && p2 < 1.0) {
      _drawPulseRing(
        canvas,
        center,
        radius: 56 * (0.88 + (0.52 * p2)),
        color: AppColors.primary.withValues(alpha: (1.0 - p2) * 0.36),
      );
    }

    // 2. Cincin orbit tipis dengan dua titik satelit berputar pelan di sekitar logo.
    final orbitAlpha = orbitFade.value.clamp(0.0, 1.0);
    if (orbitAlpha <= 0.0) return;

    const orbitRadius = 78.0;
    final orbitPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = AppColors.warmBorder.withValues(alpha: 0.72 * orbitAlpha);
    canvas.drawCircle(center, orbitRadius, orbitPaint);

    final angle = ambientAnimation.value * 2 * math.pi;
    final primaryDotPos = Offset(
      center.dx + (orbitRadius * math.cos(angle)),
      center.dy + (orbitRadius * math.sin(angle)),
    );
    final secondaryDotPos = Offset(
      center.dx + (orbitRadius * math.cos(angle + math.pi)),
      center.dy + (orbitRadius * math.sin(angle + math.pi)),
    );

    final dotPaint = Paint()..style = PaintingStyle.fill;
    dotPaint.color = AppColors.primary.withValues(alpha: 0.85 * orbitAlpha);
    canvas.drawCircle(primaryDotPos, 4.2, dotPaint);

    dotPaint.color = AppColors.secondary.withValues(alpha: 0.75 * orbitAlpha);
    canvas.drawCircle(secondaryDotPos, 3.2, dotPaint);
  }

  void _drawPulseRing(
    Canvas canvas,
    Offset center, {
    required double radius,
    required Color color,
  }) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = color;
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _OrbitAndPulsePainter oldDelegate) {
    return oldDelegate.ringProgress != ringProgress ||
        oldDelegate.orbitFade != orbitFade ||
        oldDelegate.ambientAnimation != ambientAnimation;
  }
}
