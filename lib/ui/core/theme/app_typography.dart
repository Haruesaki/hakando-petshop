import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Skala tipografi resmi Hakando (Varela Round & Nunito Sans).
abstract final class AppTypography {
  static TextStyle get h1 => GoogleFonts.varelaRound(
        fontSize: 28,
        fontWeight: FontWeight.w400,
        height: 1.25,
        letterSpacing: -0.28,
        color: AppColors.ink,
      );

  static TextStyle get h2 => GoogleFonts.varelaRound(
        fontSize: 22,
        fontWeight: FontWeight.w400,
        height: 1.3,
        letterSpacing: -0.22,
        color: AppColors.ink,
      );

  static TextStyle get title => GoogleFonts.nunitoSans(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: AppColors.ink,
      );

  static TextStyle get bodyMd => GoogleFonts.nunitoSans(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AppColors.ink,
      );

  static TextStyle get bodySemiBold => GoogleFonts.nunitoSans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: AppColors.ink,
      );

  static TextStyle get label => GoogleFonts.nunitoSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: AppColors.ink,
      );

  static TextStyle get caption => GoogleFonts.nunitoSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppColors.primaryDark,
      );

  static TextStyle get captionSmall => GoogleFonts.nunitoSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: AppColors.primaryDark,
      );

  static TextStyle get buttonPrimary => GoogleFonts.nunitoSans(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: AppColors.onCta,
      );
}
