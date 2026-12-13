import 'package:flutter/material.dart';

/// Palet warna resmi Hakando berdasarkan spesifikasi DESIGN.md.
abstract final class AppColors {
  static const Color canvas = Color(0xFFFFF7ED);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color secondaryTint = Color(0xFFFFEDD5);
  static const Color warmBorder = Color(0xFFFED7AA);
  static const Color divider = Color(0xFFF5EDE4);
  /// Border komponen interaktif (input/checkbox tidak aktif) dengan kontras ≥ 3:1 (WCAG 1.4.11).
  static const Color inputBorder = Color(0xFF8D7B71);

  static const Color primary = Color(0xFFF97316);
  static const Color secondary = Color(0xFFFB923C);
  static const Color primaryCta = Color(0xFFC2410C);
  static const Color primaryCtaHover = Color(0xFF9A3412);
  static const Color primaryDark = Color(0xFF7C2D12);

  static const Color ink = Color(0xFF1C1917);
  static const Color mutedText = Color(0xFF57534E);
  static const Color onCta = Color(0xFFFFFFFF);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerDark = Color(0xFF991B1B);
  static const Color dangerTint = Color(0xFFFEE2E2);
  static const Color success = Color(0xFF16A34A);
  static const Color successDark = Color(0xFF166534);
  static const Color successTint = Color(0xFFDCFCE7);

  /// Bayangan halus kartu permukaan: rgba(124, 45, 18, 0.07) / #7C2D1212.
  static const Color cardShadow = Color(0x127C2D12);

  /// Bayangan lembut bottom navigation bar: rgba(124, 45, 18, 0.05) / #7C2D120D.
  static const Color bottomNavShadow = Color(0x0D7C2D12);
}
