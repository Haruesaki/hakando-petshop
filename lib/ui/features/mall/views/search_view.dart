import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/catalog_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../../profile/widgets/profile_decor_background.dart';
import '../view_models/search_view_model.dart';

/// Layar 09 - Pencarian dengan riwayat pencarian, kata kunci populer,
/// dan hasil cepat real-time.
class SearchView extends StatefulWidget {
  const SearchView({
    super.key,
    this.viewModel,
  });

  final SearchViewModel? viewModel;

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  late final SearchViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? SearchViewModel();
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  void _openProduct(ProductItem product) {
    _viewModel.submitSearch();
    Navigator.of(context).pushNamed(
      AppRoutes.productDetail,
      arguments: ProductDetailRouteArguments(product: product),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final results = _viewModel.quickResults;
          final recent = _viewModel.recentSearches;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: Stack(
              children: [
                const ProfileDecorBackground(),
                SafeArea(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.sm,
                      AppSpacing.screenHorizontal,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ActiveSearchBar(
                          controller: _viewModel.queryController,
                          focusNode: _viewModel.searchFocusNode,
                          showClear: _viewModel.query.isNotEmpty,
                          onBackTap: () => Navigator.of(context).maybePop(),
                          onChanged: _viewModel.onQueryChanged,
                          onSubmitted: _viewModel.submitSearch,
                          onClearTap: _viewModel.clearQuery,
                        ),
                        if (_viewModel.isSearchingRemote) ...[
                          const SizedBox(height: 8),
                          const LinearProgressIndicator(
                            minHeight: 2.5,
                            semanticsLabel: 'Mencari produk dari server',
                            color: AppColors.primaryCta,
                            backgroundColor: AppColors.secondaryTint,
                          ),
                        ],
                        if (recent.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Semantics(
                                  header: true,
                                  child: Text(
                                    'Terakhir Dicari',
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
                                  semanticLabel: 'Hapus semua riwayat pencarian',
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusSm,
                                  ),
                                  onTap: _viewModel.clearRecentSearches,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minWidth: AppSpacing.minTouchTarget,
                                      minHeight: AppSpacing.minTouchTarget,
                                    ),
                                    child: Center(
                                      widthFactor: 1.0,
                                      heightFactor: 1.0,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: Text(
                                          'Hapus Semua',
                                          maxLines: isLargeText ? 2 : 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.label.copyWith(
                                            color: AppColors.primaryCta,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              for (final keyword in recent)
                                _RecentSearchChip(
                                  keyword: keyword,
                                  onTap: () => _viewModel.applyKeyword(keyword),
                                  onRemoveTap: () =>
                                      _viewModel.removeRecentSearch(keyword),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 18),
                        Semantics(
                          header: true,
                          child: Text(
                            'Populer di Hakando',
                            style: AppTypography.title,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            for (final keyword in _viewModel.popularKeywords)
                              _PopularKeywordPill(
                                label: keyword,
                                onTap: () => _viewModel.applyKeyword(keyword),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Semantics(
                          header: true,
                          child: Text(
                            'Hasil Cepat',
                            style: AppTypography.title,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (results.isEmpty)
                          Semantics(
                            container: true,
                            liveRegion: true,
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusLg),
                                border: Border.all(color: AppColors.warmBorder),
                              ),
                              child: Text(
                                'Tidak ditemukan produk untuk "${_viewModel.query}". Coba kata kunci lain.',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMd.copyWith(
                                  color: AppColors.mutedText,
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusLg),
                              border: Border.all(color: AppColors.warmBorder),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.cardShadow,
                                  blurRadius: 16,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusLg),
                              child: Column(
                                children: [
                                  for (int i = 0; i < results.length; i++) ...[
                                    _QuickResultTile(
                                      product: results[i],
                                      isLargeText: isLargeText,
                                      onTap: () => _openProduct(results[i]),
                                    ),
                                    if (i < results.length - 1)
                                      const Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: AppColors.divider,
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ActiveSearchBar extends StatelessWidget {
  const _ActiveSearchBar({
    required this.controller,
    required this.focusNode,
    required this.showClear,
    required this.onBackTap,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClearTap,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool showClear;
  final VoidCallback onBackTap;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClearTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Tooltip(
          excludeFromSemantics: true,
          message: 'Kembali',
          child: HakandoTapScale(
            pressedScale: 0.92,
            semanticLabel: 'Kembali',
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            onTap: onBackTap,
            child: SizedBox(
              width: AppSpacing.minTouchTarget,
              height: AppSpacing.minTouchTarget,
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/ic_arrow_left.svg',
                      width: 18,
                      height: 18,
                      excludeFromSemantics: true,
                      colorFilter: const ColorFilter.mode(
                        AppColors.ink,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.primaryCta, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 14, right: 10),
                  child: SvgPicture.asset(
                    'assets/icons/ic_search.svg',
                    width: 18,
                    height: 18,
                    excludeFromSemantics: true,
                    colorFilter: const ColorFilter.mode(
                      AppColors.primaryCta,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
                Expanded(
                  child: Semantics(
                    label: 'Cari produk petshop',
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpacing.minTouchTarget,
                      ),
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        textInputAction: TextInputAction.search,
                        textAlignVertical: TextAlignVertical.center,
                        onChanged: onChanged,
                        onSubmitted: onSubmitted,
                        style: AppTypography.bodyMd,
                        cursorColor: AppColors.primaryCta,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          hintText: 'Cari makanan kucing, pasir...',
                          hintStyle: AppTypography.bodyMd.copyWith(
                            color: AppColors.mutedText,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (showClear)
                  IconButton(
                    onPressed: onClearTap,
                    tooltip: 'Hapus kata kunci',
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.minTouchTarget,
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    icon: SvgPicture.asset(
                      'assets/icons/ic_close.svg',
                      width: 16,
                      height: 16,
                      excludeFromSemantics: true,
                      colorFilter: const ColorFilter.mode(
                        AppColors.mutedText,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentSearchChip extends StatelessWidget {
  const _RecentSearchChip({
    required this.keyword,
    required this.onTap,
    required this.onRemoveTap,
  });

  final String keyword;
  final VoidCallback onTap;
  final VoidCallback onRemoveTap;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: HakandoTapScale(
              pressedScale: 0.96,
              semanticLabel: 'Cari lagi $keyword',
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(AppSpacing.radiusFull),
              ),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/ic_clock.svg',
                        width: 13,
                        height: 13,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          keyword,
                          maxLines: isLargeText ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          HakandoTapScale(
            pressedScale: 0.9,
            semanticLabel: 'Hapus riwayat $keyword',
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(AppSpacing.radiusFull),
            ),
            onTap: onRemoveTap,
            child: SizedBox(
              width: AppSpacing.minTouchTarget,
              height: AppSpacing.minTouchTarget,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/ic_close.svg',
                  width: 13,
                  height: 13,
                  excludeFromSemantics: true,
                  colorFilter: const ColorFilter.mode(
                    AppColors.mutedText,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PopularKeywordPill extends StatelessWidget {
  const _PopularKeywordPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HakandoTapScale(
      pressedScale: 0.95,
      semanticLabel: 'Cari kata kunci populer $label',
      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSpacing.minTouchTarget,
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Center(
          widthFactor: 1.0,
          heightFactor: 1.0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.secondaryTint,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            ),
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickResultTile extends StatelessWidget {
  const _QuickResultTile({
    required this.product,
    required this.isLargeText,
    required this.onTap,
  });

  final ProductItem product;
  final bool isLargeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HakandoTapScale(
      pressedScale: 0.985,
      semanticLabel:
          '${product.name}, rating ${product.rating.toStringAsFixed(1)}, ${product.formattedPrice}',
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: HakandoNetworkImage(
                    imageUrl: product.imageUrl,
                    fallbackAsset: 'assets/icons/ic_product_placeholder.svg',
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    fallbackSize: 24,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: isLargeText ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySemiBold,
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        SvgPicture.asset(
                          'assets/icons/ic_star.svg',
                          width: 12,
                          height: 12,
                          excludeFromSemantics: true,
                        ),
                        Text(
                          product.rating.toStringAsFixed(1),
                          style: AppTypography.caption.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '• ${product.formattedPrice}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.primaryCta,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
