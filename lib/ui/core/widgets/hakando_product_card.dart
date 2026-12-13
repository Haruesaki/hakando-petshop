import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'hakando_tap_scale.dart';

/// Kartu produk katalog 2 kolom Hakando dengan badge kategori, judul, harga,
/// serta rating bintang dan jumlah terjual (tanpa tombol tambah langsung).
class HakandoProductCard extends StatelessWidget {
  const HakandoProductCard({
    super.key,
    required this.name,
    required this.category,
    required this.priceLabel,
    required this.rating,
    required this.soldCount,
    required this.onTap,
    this.imageWidget,
  });

  final String name;
  final String category;
  final String priceLabel;
  final double rating;
  final int soldCount;
  final VoidCallback onTap;

  /// Widget gambar opsional (mis. Image.network / Image.asset). Jika null,
  /// menampilkan placeholder paw lokal resmi Hakando.
  final Widget? imageWidget;

  @override
  Widget build(BuildContext context) {
    final ratingText = rating.toStringAsFixed(1);

    return HakandoTapScale(
      pressedScale: 0.97,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      semanticLabel:
          '$name, kategori $category, $priceLabel, rating $ratingText, $soldCount terjual',
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.warmBorder),
          boxShadow: const [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 118,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              clipBehavior: Clip.antiAlias,
              child: ExcludeSemantics(
                child: imageWidget ??
                    Center(
                      child: SvgPicture.asset(
                        'assets/icons/ic_product_placeholder.svg',
                        width: 48,
                        height: 48,
                      ),
                    ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.secondaryTint,
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              ),
              child: Text(
                category,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.primaryDark,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySemiBold,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              priceLabel,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.title.copyWith(
                color: AppColors.primaryCta,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: 2,
              children: [
                SvgPicture.asset(
                  'assets/icons/ic_star.svg',
                  width: 13,
                  height: 13,
                ),
                Text(
                  ratingText,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  '• $soldCount terjual',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
