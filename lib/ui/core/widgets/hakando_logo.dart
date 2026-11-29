import 'package:flutter/material.dart';

/// Menampilkan logo resmi Hakando dari aset lokal.
class HakandoLogo extends StatelessWidget {
  const HakandoLogo({
    super.key,
    this.size = 40,
    this.excludeFromSemantics = false,
  });

  final double size;
  final bool excludeFromSemantics;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo_hakando.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: excludeFromSemantics,
      semanticLabel: excludeFromSemantics ? null : 'Logo Hakando',
    );
  }
}
