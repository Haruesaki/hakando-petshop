import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hakando_bottom_nav.dart';
import '../../mall/widgets/catalog_product_grid.dart';
import '../../profile/widgets/profile_decor_background.dart';
import '../view_models/home_view_model.dart';
import '../widgets/home_best_sellers_section.dart';
import '../widgets/home_categories_section.dart';
import '../widgets/home_header.dart';
import '../widgets/home_promo_banner.dart';
import '../widgets/home_search_trigger.dart';

/// Layar 05 - Beranda & 05b - Beranda (Kategori) untuk aplikasi Hakando.
class HomeView extends StatefulWidget {
  const HomeView({
    super.key,
    this.viewModel,
  });

  final HomeViewModel? viewModel;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final HomeViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? HomeViewModel();
    unawaited(_viewModel.initialize());
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  void _onTabSelected(int index) {
    if (index == 0) return;
    switch (index) {
      case 1:
        Navigator.of(context).pushReplacementNamed(AppRoutes.mall);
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
          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: Stack(
              children: [
                const ProfileDecorBackground(),
                SafeArea(
                  child: RefreshIndicator(
                    color: AppColors.primaryCta,
                    onRefresh: () => _viewModel.initialize(forceRefresh: true),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        AppSpacing.sm,
                        AppSpacing.screenHorizontal,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_viewModel.isLoading)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: LinearProgressIndicator(
                                minHeight: 2.5,
                                semanticsLabel: 'Memuat katalog beranda',
                                color: AppColors.primaryCta,
                                backgroundColor: AppColors.secondaryTint,
                              ),
                            ),
                          HomeHeader(
                            greetingName: _viewModel.greetingName,
                            userInitials: _viewModel.userInitials,
                            petSubtitle: _viewModel.petSubtitle,
                            hasUnreadChat: _viewModel.hasUnreadChat,
                            cartCount: _viewModel.cartCount,
                            onChatTap: () => Navigator.of(context).pushNamed(
                              AppRoutes.chats,
                            ),
                            onCartTap: () => Navigator.of(context).pushNamed(
                              AppRoutes.cart,
                            ),
                          ),
                          if (_viewModel.errorMessage != null) ...[
                            const SizedBox(height: 10),
                            CatalogErrorBanner(
                              message: _viewModel.errorMessage!,
                              onRetryTap: () =>
                                  _viewModel.initialize(forceRefresh: true),
                            ),
                          ],
                          const SizedBox(height: 12),
                          HomeSearchTrigger(
                            placeholder:
                                'Cari makanan kucing, pasir, vitamin...',
                            onTap: () => Navigator.of(context).pushNamed(
                              AppRoutes.search,
                            ),
                          ),
                          const SizedBox(height: 12),
                          HomePromoBanner(
                            banners: _viewModel.promoBanners,
                            activeIndex: _viewModel.activePromoIndex,
                            onPageChanged: _viewModel.setPromoIndex,
                            onBannerTap: (banner) => Navigator.of(context)
                                .pushNamed(
                              AppRoutes.categoryDetail,
                              arguments: CategoryDetailRouteArguments(
                                categoryId: banner.targetCategoryId,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          HomeCategoriesSection(
                            categories: _viewModel.visibleCategories,
                            isExpanded: _viewModel.isCategoriesExpanded,
                            onToggleExpand: _viewModel.toggleCategoriesExpanded,
                            onCategoryTap: (category) =>
                                Navigator.of(context).pushNamed(
                              AppRoutes.categoryDetail,
                              arguments: CategoryDetailRouteArguments(
                                categoryId: category.id,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          HomeBestSellersSection(
                            products: _viewModel.bestSellers,
                            onViewAllTap: () => _onTabSelected(1),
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
                ),
              ],
            ),
            bottomNavigationBar: HakandoBottomNav(
              currentIndex: 0,
              onTap: _onTabSelected,
            ),
          );
        },
      ),
    );
  }
}
