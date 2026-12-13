import 'package:flutter/material.dart';

import '../../../../domain/models/catalog_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_product_card.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Bagian Pilihan Terbaik pada layar 05 - Beranda dengan grid produk 2 kolom.
class HomeBestSellersSection extends StatelessWidget {
  const HomeBestSellersSection({
    super.key,
    required this.products,
    required this.onViewAllTap,
    required this.onProductTap,
  });

  final List<ProductItem> products;
  final VoidCallback onViewAllTap;
  final ValueChanged<ProductItem> onProductTap;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    final rows = <List<ProductItem>>[];
    for (int i = 0; i < products.length; i += 2) {
      final end = (i + 2).clamp(0, products.length);
      rows.add(products.sublist(i, end));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Pilihan Terbaik',
                  maxLines: isLargeText ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: HakandoTapScale(
                pressedScale: 0.94,
                semanticLabel: 'Lihat semua produk pilihan terbaik',
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                onTap: onViewAllTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  child: Center(
                    widthFactor: 1.0,
                    heightFactor: 1.0,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'Lihat Semua',
                              maxLines: isLargeText ? 2 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.label.copyWith(
                                color: AppColors.primaryCta,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.primaryCta,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (products.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(color: AppColors.warmBorder),
            ),
            child: Text(
              'Belum ada produk pilihan saat ini.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMd.copyWith(color: AppColors.mutedText),
            ),
          )
        else
          for (int r = 0; r < rows.length; r++) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildProductCard(rows[r][0])),
                  const SizedBox(width: 14),
                  Expanded(
                    child: rows[r].length > 1
                        ? _buildProductCard(rows[r][1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            if (r < rows.length - 1) const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _buildProductCard(ProductItem product) {
    return HakandoProductCard(
      name: product.name,
      category: product.categoryLabel,
      priceLabel: product.formattedPrice,
      rating: product.rating,
      soldCount: product.soldCount,
      imageWidget: HakandoNetworkImage(
        imageUrl: product.imageUrl,
        fallbackAsset: 'assets/icons/ic_product_placeholder.svg',
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        fallbackSize: 48,
      ),
      onTap: () => onProductTap(product),
    );
  }
}
