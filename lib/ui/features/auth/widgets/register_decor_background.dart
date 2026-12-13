import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Ornamen dekoratif pojok kanan atas untuk layar 04 - Daftar.
class RegisterDecorBackground extends StatelessWidget {
  const RegisterDecorBackground({super.key});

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
              top: 74,
              right: 30,
              child: Transform.rotate(
                angle: -18 * math.pi / 180,
                child: SvgPicture.asset(
                  'assets/icons/decor_paw_top.svg',
                  width: 34,
                  height: 34,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
