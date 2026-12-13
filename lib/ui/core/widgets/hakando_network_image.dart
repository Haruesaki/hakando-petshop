import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Widget gambar jaringan dengan fallback aset SVG lokal saat URL kosong,
/// gagal dimuat, atau sedang dalam proses pemuatan.
class HakandoNetworkImage extends StatelessWidget {
  const HakandoNetworkImage({
    super.key,
    required this.fallbackAsset,
    this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackSize,
    this.fallbackPadding = EdgeInsets.zero,
    this.fallbackColorFilter,
    this.borderRadius,
  });

  final String? imageUrl;
  final String fallbackAsset;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double? fallbackSize;
  final EdgeInsetsGeometry fallbackPadding;
  final ColorFilter? fallbackColorFilter;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final fallbackWidget = _buildFallback();
    final trimmedUrl = imageUrl?.trim();

    Widget content;
    if (trimmedUrl != null && trimmedUrl.isNotEmpty) {
      content = Image.network(
        trimmedUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => fallbackWidget,
        loadingBuilder: (_, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }
          return fallbackWidget;
        },
      );
    } else {
      content = fallbackWidget;
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }
    return content;
  }

  Widget _buildFallback() {
    final hasCustomPadding = fallbackPadding != EdgeInsets.zero;
    Widget fallback = SvgPicture.asset(
      fallbackAsset,
      width: fallbackSize ?? (hasCustomPadding ? null : width),
      height: fallbackSize ?? (hasCustomPadding ? null : height),
      fit: BoxFit.contain,
      colorFilter: fallbackColorFilter,
    );

    if (fallbackSize != null) {
      fallback = Center(child: fallback);
    }

    if (hasCustomPadding) {
      fallback = Padding(
        padding: fallbackPadding,
        child: Center(child: fallback),
      );
    }

    if (width != null || height != null) {
      fallback = SizedBox(
        width: width,
        height: height,
        child: fallback,
      );
    }

    return fallback;
  }
}
