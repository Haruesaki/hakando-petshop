import 'package:flutter/material.dart';

/// Membangun widget gambar jaringan standar untuk platform non-web dan test VM.
Widget buildPlatformNetworkImage({
  required String imageUrl,
  required Widget fallbackWidget,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  BorderRadius? borderRadius,
  String? semanticLabel,
}) {
  return Image.network(
    imageUrl,
    width: width,
    height: height,
    fit: fit,
    semanticLabel: semanticLabel,
    errorBuilder: (_, _, _) => fallbackWidget,
    loadingBuilder: (_, child, loadingProgress) {
      if (loadingProgress == null) {
        return child;
      }
      return fallbackWidget;
    },
  );
}
