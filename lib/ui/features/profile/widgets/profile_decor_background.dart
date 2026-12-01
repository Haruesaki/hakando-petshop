import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class ProfileDecorBackground extends StatelessWidget {
  const ProfileDecorBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -52,
      right: -58,
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: Container(
            width: 196,
            height: 196,
            decoration: const BoxDecoration(
              color: AppColors.secondaryTint,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
