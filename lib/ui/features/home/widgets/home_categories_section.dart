import 'package:flutter/material.dart';

import '../../../../domain/models/catalog_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Bagian grid kategori Beranda yang mendukung state ringkas (05)
/// dan state diperluas 8 kategori (05b).
class HomeCategoriesSection extends StatelessWidget {
  const HomeCategoriesSection({
    super.key,
    required this.categories,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onCategoryTap,
  });

  final List<CategoryItem> categories;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final ValueChanged<CategoryItem> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final columns = isLargeText ? 2 : 4;

    final rows = <List<CategoryItem>>[];
    for (int i = 0; i < categories.length; i += columns) {
      final end = (i + columns).clamp(0, categories.length);
      rows.add(categories.sublist(i, end));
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
                  'Kategori',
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
                semanticLabel:
                    isExpanded ? 'Tutup daftar kategori' : 'Lihat semua kategori',
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                onTap: onToggleExpand,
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
                              isExpanded ? 'Tutup' : 'Lihat Semua',
                              maxLines: isLargeText ? 2 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.label.copyWith(
                                color: AppColors.primaryCta,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            isExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.chevron_right_rounded,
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
        if (disableAnimations)
          _buildGrid(rows, columns, isLargeText)
        else
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _buildGrid(rows, columns, isLargeText),
          ),
      ],
    );
  }

  Widget _buildGrid(
    List<List<CategoryItem>> rows,
    int columns,
    bool isLargeText,
  ) {
    return Column(
      children: [
        for (int r = 0; r < rows.length; r++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int c = 0; c < columns; c++) ...[
                Expanded(
                  child: c < rows[r].length
                      ? _CategoryTile(
                          category: rows[r][c],
                          isLargeText: isLargeText,
                          onTap: () => onCategoryTap(rows[r][c]),
                        )
                      : const SizedBox.shrink(),
                ),
                if (c < columns - 1) const SizedBox(width: 10),
              ],
            ],
          ),
          if (r < rows.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.isLargeText,
    required this.onTap,
  });

  final CategoryItem category;
  final bool isLargeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HakandoTapScale(
      pressedScale: 0.94,
      semanticLabel: 'Kategori ${category.name}',
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: AppColors.warmBorder),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: HakandoNetworkImage(
                  imageUrl: category.imageUrl,
                  fallbackAsset: category.iconAsset,
                  width: 22,
                  height: 22,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              textAlign: TextAlign.center,
              maxLines: isLargeText ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(color: AppColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}
