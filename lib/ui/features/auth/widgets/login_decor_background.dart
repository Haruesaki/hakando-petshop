import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Ornamen dekoratif pojok kanan atas (blob hangat, tulang, dan paw)
/// sesuai desain Figma 02 - Masuk.
class LoginDecorBackground extends StatelessWidget {
  const LoginDecorBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Stack(
          children: [
            Positioned(
              top: -65,
              right: -65,
              child: SvgPicture.asset(
                'assets/icons/decor_blob_top.svg',
                width: 210,
                height: 210,
              ),
            ),
            Positioned(
              top: 58,
              right: 95,
              child: Transform.rotate(
                angle: -18 * math.pi / 180,
                child: SvgPicture.asset(
                  'assets/icons/decor_bone_top.svg',
                  width: 26,
                  height: 26,
                ),
              ),
            ),
            Positioned(
              top: 88,
              right: 37,
              child: Transform.rotate(
                angle: 16 * math.pi / 180,
                child: SvgPicture.asset(
                  'assets/icons/decor_paw_top.svg',
                  width: 28,
                  height: 28,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
