import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'hakando_network_image_stub.dart'
    if (dart.library.js_interop) 'hakando_network_image_web.dart';

/// Widget gambar jaringan dengan fallback aset SVG lokal atau widget kustom saat URL kosong,
/// gagal dimuat, atau sedang dalam proses pemuatan.
class HakandoNetworkImage extends StatelessWidget {
  const HakandoNetworkImage({
    super.key,
    this.fallbackAsset = 'assets/icons/ic_product_placeholder.svg',
    this.fallbackWidget,
    this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackSize,
    this.fallbackPadding = EdgeInsets.zero,
    this.fallbackColorFilter,
    this.borderRadius,
    this.semanticLabel,
  });

  final String? imageUrl;
  final String fallbackAsset;
  final Widget? fallbackWidget;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double? fallbackSize;
  final EdgeInsetsGeometry fallbackPadding;
  final ColorFilter? fallbackColorFilter;
  final BorderRadius? borderRadius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedFallback = fallbackWidget ?? _buildFallback();
    final trimmedUrl = imageUrl?.trim();

    Widget content;
    if (trimmedUrl != null && trimmedUrl.isNotEmpty) {
      content = buildPlatformNetworkImage(
        imageUrl: trimmedUrl,
        fallbackWidget: resolvedFallback,
        width: width,
        height: height,
        fit: fit,
        borderRadius: borderRadius,
        semanticLabel: semanticLabel,
      );
    } else {
      content = resolvedFallback;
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
