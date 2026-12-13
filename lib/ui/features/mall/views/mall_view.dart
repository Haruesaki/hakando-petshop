import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hakando_bottom_nav.dart';
import '../../../core/widgets/hakando_filter_chip.dart';
import '../../../core/widgets/hakando_tab_app_bar.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../../home/widgets/home_search_trigger.dart';
import '../../profile/widgets/profile_decor_background.dart';
import '../view_models/mall_view_model.dart';
import '../widgets/catalog_product_grid.dart';

/// Layar 06 - Mall untuk menjelajahi seluruh katalog produk Hakando.
class MallView extends StatefulWidget {
  const MallView({
    super.key,
    this.viewModel,
  });

  final MallViewModel? viewModel;

  @override
  State<MallView> createState() => _MallViewState();
}

class _MallViewState extends State<MallView> {
  late final MallViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? MallViewModel();
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _openSortSheet() async {
    final chosen = await showCatalogSortSheet(
      context,
      currentOption: _viewModel.sortOption,
    );
    if (chosen != null) {
      _viewModel.selectSort(chosen);
    }
  }

  void _onTabSelected(int index) {
    if (index == 1) return;
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      case 2:
        Navigator.of(context).pushReplacementNamed(AppRoutes.orders);
      case 3:
        Navigator.of(context).pushReplacementNamed(
          AppRoutes.profile,
          arguments: const ProfileRouteArguments(isVerifiedOnline: true),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final products = _viewModel.products;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: Stack(
              children: [
                const ProfileDecorBackground(),
                SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.sm,
                      AppSpacing.screenHorizontal,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HakandoTabAppBar(
                          title: 'Mall',
                          hasUnreadChat: _viewModel.hasUnreadChat,
                          cartCount: _viewModel.cartCount,
                          onChatTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.chats,
                          ),
                          onCartTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.cart,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: HomeSearchTrigger(
                                placeholder: 'Cari makanan, pasir, mainan...',
                                onTap: () => Navigator.of(context).pushNamed(
                                  AppRoutes.search,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Tooltip(
                              excludeFromSemantics: true,
                              message: 'Filter dan urutkan',
                              child: HakandoTapScale(
                                pressedScale: 0.94,
                                semanticLabel: 'Filter dan urutkan produk',
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                                onTap: _openSortSheet,
                                child: Container(
                                  width: AppSpacing.minTouchTarget,
                                  height: AppSpacing.minTouchTarget,
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusMd,
                                    ),
                                    border:
                                        Border.all(color: AppColors.inputBorder),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: AppColors.cardShadow,
                                        blurRadius: 16,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: SvgPicture.asset(
                                      'assets/icons/ic_filter.svg',
                                      width: 18,
                                      height: 18,
                                      excludeFromSemantics: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (int i = 0;
                                  i < MallViewModel.filterChips.length;
                                  i++) ...[
                                HakandoFilterChip(
                                  label: MallViewModel.filterChips[i],
                                  isSelected: _viewModel.selectedFilter ==
                                      MallViewModel.filterChips[i],
                                  onTap: () => _viewModel.selectFilter(
                                    MallViewModel.filterChips[i],
                                  ),
                                ),
                                if (i < MallViewModel.filterChips.length - 1)
                                  const SizedBox(width: AppSpacing.sm),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        CatalogMetaSortRow(
                          productCount: products.length,
                          sortOption: _viewModel.sortOption,
                          onSortTap: _openSortSheet,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        CatalogProductGrid(
                          products: products,
                          onProductTap: (product) =>
                              Navigator.of(context).pushNamed(
                            AppRoutes.productDetail,
                            arguments: ProductDetailRouteArguments(
                              product: product,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: HakandoBottomNav(
              currentIndex: 1,
              onTap: _onTabSelected,
            ),
          );
        },
      ),
    );
  }
}
