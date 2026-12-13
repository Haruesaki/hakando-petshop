import 'package:flutter/material.dart';

import '../../../../domain/models/catalog_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_product_card.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Baris meta jumlah produk dan pemicu urutkan untuk Mall & Detail Kategori.
class CatalogMetaSortRow extends StatelessWidget {
  const CatalogMetaSortRow({
    super.key,
    required this.productCount,
    required this.sortOption,
    required this.onSortTap,
  });

  final int productCount;
  final CatalogSortOption sortOption;
  final VoidCallback onSortTap;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return Row(
      children: [
        Expanded(
          child: Text(
            'Menampilkan $productCount produk',
            maxLines: isLargeText ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              color: AppColors.mutedText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: HakandoTapScale(
            pressedScale: 0.94,
            semanticLabel: 'Urutkan produk: ${sortOption.label}',
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            onTap: onSortTap,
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
                          sortOption.label,
                          maxLines: isLargeText ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            color: AppColors.primaryCta,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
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
    );
  }
}

/// Grid produk 2 kolom adaptif dengan dukungan empty state ramah.
class CatalogProductGrid extends StatelessWidget {
  const CatalogProductGrid({
    super.key,
    required this.products,
    required this.onProductTap,
    this.emptyMessage = 'Belum ada produk yang cocok untuk kategori ini.',
  });

  final List<ProductItem> products;
  final ValueChanged<ProductItem> onProductTap;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.warmBorder),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.pets_rounded,
              size: 36,
              color: AppColors.primaryCta,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMd.copyWith(color: AppColors.mutedText),
            ),
          ],
        ),
      );
    }

    final rows = <List<ProductItem>>[];
    for (int i = 0; i < products.length; i += 2) {
      final end = (i + 2).clamp(0, products.length);
      rows.add(products.sublist(i, end));
    }

    return Column(
      children: [
        for (int r = 0; r < rows.length; r++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: HakandoProductCard(
                    name: rows[r][0].name,
                    category: rows[r][0].categoryLabel,
                    priceLabel: rows[r][0].formattedPrice,
                    rating: rows[r][0].rating,
                    soldCount: rows[r][0].soldCount,
                    onTap: () => onProductTap(rows[r][0]),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: rows[r].length > 1
                      ? HakandoProductCard(
                          name: rows[r][1].name,
                          category: rows[r][1].categoryLabel,
                          priceLabel: rows[r][1].formattedPrice,
                          rating: rows[r][1].rating,
                          soldCount: rows[r][1].soldCount,
                          onTap: () => onProductTap(rows[r][1]),
                        )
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
}

/// Membuka bottom sheet pemilihan urutan produk.
Future<CatalogSortOption?> showCatalogSortSheet(
  BuildContext context, {
  required CatalogSortOption currentOption,
}) {
  return showModalBottomSheet<CatalogSortOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusLg),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text('Urutkan Produk', style: AppTypography.title),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final option in CatalogSortOption.values)
                  Semantics(
                    selected: option == currentOption,
                    child: ListTile(
                      selected: option == currentOption,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      minVerticalPadding: 12,
                      title: Text(
                        option.label,
                        style: AppTypography.bodySemiBold.copyWith(
                          color: option == currentOption
                              ? AppColors.primaryCta
                              : AppColors.ink,
                        ),
                      ),
                      trailing: option == currentOption
                          ? const ExcludeSemantics(
                              child: Icon(
                                Icons.check_rounded,
                                color: AppColors.primaryCta,
                              ),
                            )
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop(option),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
