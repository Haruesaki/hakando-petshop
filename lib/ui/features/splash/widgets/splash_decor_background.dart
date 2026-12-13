import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';

/// Latar dekoratif 60fps untuk Splash Screen dengan ornamen SVG, partikel lembut,
/// dan kilau dinamis yang digerakkan murni melalui Transform & CustomPainter.
class SplashDecorBackground extends StatefulWidget {
  const SplashDecorBackground({
    super.key,
    required this.entranceAnimation,
    required this.ambientAnimation,
  });

  final Animation<double> entranceAnimation;
  final Animation<double> ambientAnimation;

  @override
  State<SplashDecorBackground> createState() => _SplashDecorBackgroundState();
}

class _SplashDecorBackgroundState extends State<SplashDecorBackground> {
  late Animation<double> _blobEntrance;
  late Animation<double> _ornamentEntrance;
  late Animation<double> _secondaryOrnamentEntrance;
  late Animation<double> _glowLeftFade;
  late Animation<double> _glowRightFade;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  @override
  void didUpdateWidget(covariant SplashDecorBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entranceAnimation != widget.entranceAnimation) {
      _initAnimations();
    }
  }

  void _initAnimations() {
    _blobEntrance = CurvedAnimation(
      parent: widget.entranceAnimation,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
    );
    _ornamentEntrance = CurvedAnimation(
      parent: widget.entranceAnimation,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );
    _secondaryOrnamentEntrance = CurvedAnimation(
      parent: widget.entranceAnimation,
      curve: const Interval(0.08, 0.68, curve: Curves.easeOutCubic),
    );
    _glowLeftFade =
        _blobEntrance.drive(Tween<double>(begin: 0.30, end: 0.55));
    _glowRightFade =
        _blobEntrance.drive(Tween<double>(begin: 0.25, end: 0.45));
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Lapisan partikel mikro & sparkles pada kanvas tunggal (zero widget overhead).
              Positioned.fill(
                child: CustomPaint(
                  painter: _AmbientParticlesPainter(
                    entranceAnimation: _ornamentEntrance,
                    ambientAnimation: widget.ambientAnimation,
                  ),
                ),
              ),
              Positioned(
                top: -90,
                left: -80,
                child: FadeTransition(
                  opacity: _glowLeftFade,
                  child: _BreathingCircle(
                    entrance: _blobEntrance,
                    ambient: widget.ambientAnimation,
                    phaseOffset: 0.0,
                    size: 240,
                    color: AppColors.secondaryTint,
                  ),
                ),
              ),
              Positioned(
                bottom: -110,
                right: -85,
                child: FadeTransition(
                  opacity: _glowRightFade,
                  child: _BreathingCircle(
                    entrance: _blobEntrance,
                    ambient: widget.ambientAnimation,
                    phaseOffset: 1.6,
                    size: 270,
                    color: AppColors.secondaryTint,
                  ),
                ),
              ),
              Positioned(
                top: -72,
                right: -68,
                child: FadeTransition(
                  opacity: _blobEntrance,
                  child: AnimatedBuilder(
                    animation: _blobEntrance,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: 0.68 + (0.32 * _blobEntrance.value),
                        child: child,
                      );
                    },
                    child: RepaintBoundary(
                      child: SvgPicture.asset(
                        'assets/icons/decor_blob_top.svg',
                        width: 235,
                        height: 235,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 64,
                right: 108,
                child: _FloatingOrnament(
                  entrance: _ornamentEntrance,
                  ambient: widget.ambientAnimation,
                  baseAngle: -18 * math.pi / 180,
                  driftRadius: const Offset(4, 8),
                  phaseOffset: 0.0,
                  child: SvgPicture.asset(
                    'assets/icons/decor_bone_top.svg',
                    width: 28,
                    height: 28,
                  ),
                ),
              ),
              Positioned(
                top: 112,
                right: 36,
                child: _FloatingOrnament(
                  entrance: _ornamentEntrance,
                  ambient: widget.ambientAnimation,
                  baseAngle: 16 * math.pi / 180,
                  driftRadius: const Offset(-5, 7),
                  phaseOffset: 1.4,
                  child: SvgPicture.asset(
                    'assets/icons/decor_paw_top.svg',
                    width: 30,
                    height: 30,
                  ),
                ),
              ),
              Positioned(
                top: 162,
                left: 34,
                child: _FloatingOrnament(
                  entrance: _secondaryOrnamentEntrance,
                  ambient: widget.ambientAnimation,
                  baseAngle: -14 * math.pi / 180,
                  driftRadius: const Offset(5, -6),
                  phaseOffset: 2.3,
                  child: Opacity(
                    opacity: 0.25,
                    child: SvgPicture.asset(
                      'assets/icons/ic_promo_paw.svg',
                      width: 20,
                      height: 20,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 136,
                left: 30,
                child: _FloatingOrnament(
                  entrance: _ornamentEntrance,
                  ambient: widget.ambientAnimation,
                  baseAngle: -14 * math.pi / 180,
                  driftRadius: const Offset(4, 7),
                  phaseOffset: 2.9,
                  child: SvgPicture.asset(
                    'assets/icons/decor_paw_top.svg',
                    width: 26,
                    height: 26,
                  ),
                ),
              ),
              Positioned(
                bottom: 82,
                left: 86,
                child: _FloatingOrnament(
                  entrance: _secondaryOrnamentEntrance,
                  ambient: widget.ambientAnimation,
                  baseAngle: 22 * math.pi / 180,
                  driftRadius: const Offset(-4, -6),
                  phaseOffset: 4.1,
                  child: SvgPicture.asset(
                    'assets/icons/decor_bone_top.svg',
                    width: 22,
                    height: 22,
                  ),
                ),
              ),
              Positioned(
                bottom: 148,
                right: 34,
                child: _FloatingOrnament(
                  entrance: _secondaryOrnamentEntrance,
                  ambient: widget.ambientAnimation,
                  baseAngle: 18 * math.pi / 180,
                  driftRadius: const Offset(-5, 6),
                  phaseOffset: 3.6,
                  child: Opacity(
                    opacity: 0.25,
                    child: SvgPicture.asset(
                      'assets/icons/ic_promo_paw.svg',
                      width: 18,
                      height: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BreathingCircle extends StatelessWidget {
  const _BreathingCircle({
    required this.entrance,
    required this.ambient,
    required this.phaseOffset,
    required this.size,
    required this.color,
  });

  final Animation<double> entrance;
  final Animation<double> ambient;
  final double phaseOffset;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([entrance, ambient]),
      builder: (context, child) {
        final phase = (ambient.value * 2 * math.pi) + phaseOffset;
        final breath = 0.96 + (math.sin(phase) * 0.04);
        final scale = breath * (0.72 + (0.28 * entrance.value));
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}

class _FloatingOrnament extends StatelessWidget {
  const _FloatingOrnament({
    required this.entrance,
    required this.ambient,
    required this.baseAngle,
    required this.driftRadius,
    required this.phaseOffset,
    required this.child,
  });

  final Animation<double> entrance;
  final Animation<double> ambient;
  final double baseAngle;
  final Offset driftRadius;
  final double phaseOffset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: entrance,
      child: AnimatedBuilder(
        animation: Listenable.merge([entrance, ambient]),
        builder: (context, cachedChild) {
          final phase = (ambient.value * 2 * math.pi) + phaseOffset;
          final dx = math.cos(phase) * driftRadius.dx;
          final dy = math.sin(phase) * driftRadius.dy;
          final angle = baseAngle + (math.sin(phase) * 0.07);
          final scale = 0.55 + (0.45 * entrance.value);

          return Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.scale(
              scale: scale,
              child: Transform.rotate(
                angle: angle,
                child: cachedChild,
              ),
            ),
          );
        },
        child: RepaintBoundary(child: child),
      ),
    );
  }
}

class _ParticleSpec {
  const _ParticleSpec({
    required this.xFactor,
    required this.yFactor,
    required this.radius,
    required this.ampX,
    required this.ampY,
    required this.phase,
    required this.isSparkle,
    required this.color,
  });

  final double xFactor;
  final double yFactor;
  final double radius;
  final double ampX;
  final double ampY;
  final double phase;
  final bool isSparkle;
  final Color color;
}

class _AmbientParticlesPainter extends CustomPainter {
  _AmbientParticlesPainter({
    required this.entranceAnimation,
    required this.ambientAnimation,
  }) : super(
          repaint: Listenable.merge([entranceAnimation, ambientAnimation]),
        );

  final Animation<double> entranceAnimation;
  final Animation<double> ambientAnimation;

  static const List<_ParticleSpec> _particles = [
    _ParticleSpec(
      xFactor: 0.14,
      yFactor: 0.22,
      radius: 5.0,
      ampX: 8,
      ampY: 12,
      phase: 0.2,
      isSparkle: false,
      color: AppColors.warmBorder,
    ),
    _ParticleSpec(
      xFactor: 0.84,
      yFactor: 0.30,
      radius: 6.5,
      ampX: -7,
      ampY: 10,
      phase: 1.1,
      isSparkle: true,
      color: AppColors.primary,
    ),
    _ParticleSpec(
      xFactor: 0.20,
      yFactor: 0.42,
      radius: 5.5,
      ampX: 6,
      ampY: -9,
      phase: 2.0,
      isSparkle: true,
      color: AppColors.secondary,
    ),
    _ParticleSpec(
      xFactor: 0.88,
      yFactor: 0.56,
      radius: 4.5,
      ampX: -8,
      ampY: 11,
      phase: 2.8,
      isSparkle: false,
      color: AppColors.warmBorder,
    ),
    _ParticleSpec(
      xFactor: 0.12,
      yFactor: 0.66,
      radius: 6.0,
      ampX: 7,
      ampY: -10,
      phase: 3.7,
      isSparkle: false,
      color: AppColors.secondary,
    ),
    _ParticleSpec(
      xFactor: 0.78,
      yFactor: 0.72,
      radius: 6.0,
      ampX: -6,
      ampY: -8,
      phase: 4.5,
      isSparkle: true,
      color: AppColors.primary,
    ),
    _ParticleSpec(
      xFactor: 0.32,
      yFactor: 0.18,
      radius: 4.0,
      ampX: 5,
      ampY: 8,
      phase: 5.1,
      isSparkle: true,
      color: AppColors.primaryCta,
    ),
    _ParticleSpec(
      xFactor: 0.68,
      yFactor: 0.84,
      radius: 5.0,
      ampX: -6,
      ampY: 9,
      phase: 0.9,
      isSparkle: false,
      color: AppColors.warmBorder,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final entrance = entranceAnimation.value.clamp(0.0, 1.0);
    if (entrance <= 0.0) return;

    final t = ambientAnimation.value * 2 * math.pi;
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in _particles) {
      final phase = t + p.phase;
      final cx = (p.xFactor * size.width) + (math.cos(phase) * p.ampX);
      final cy = (p.yFactor * size.height) + (math.sin(phase) * p.ampY);
      final twinkle = 0.45 + (0.55 * ((math.sin(phase * 1.5) + 1) / 2));
      final alpha = (0.55 * entrance * twinkle).clamp(0.0, 1.0);
      paint.color = p.color.withValues(alpha: alpha);

      if (p.isSparkle) {
        final r = p.radius * (0.85 + 0.25 * twinkle);
        final path = Path()
          ..moveTo(cx, cy - r)
          ..quadraticBezierTo(cx, cy, cx + r, cy)
          ..quadraticBezierTo(cx, cy, cx, cy + r)
          ..quadraticBezierTo(cx, cy, cx - r, cy)
          ..quadraticBezierTo(cx, cy, cx, cy - r)
          ..close();
        canvas.drawPath(path, paint);
      } else {
        canvas.drawCircle(Offset(cx, cy), p.radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientParticlesPainter oldDelegate) {
    return oldDelegate.entranceAnimation != entranceAnimation ||
        oldDelegate.ambientAnimation != ambientAnimation;
  }
}
