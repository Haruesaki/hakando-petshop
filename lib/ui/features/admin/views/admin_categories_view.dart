import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/admin_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_categories_view_model.dart';
import '../widgets/admin_bottom_nav.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A03 - Kelola Kategori Admin Hakando.
class AdminCategoriesView extends StatefulWidget {
  const AdminCategoriesView({super.key, this.viewModel});

  final AdminCategoriesViewModel? viewModel;

  @override
  State<AdminCategoriesView> createState() => _AdminCategoriesViewState();
}

class _AdminCategoriesViewState extends State<AdminCategoriesView> {
  late final AdminCategoriesViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminCategoriesViewModel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _viewModel.refreshData(force: false);
    });
  }

  @override
  void dispose() {
    if (_ownsViewModel) _viewModel.dispose();
    super.dispose();
  }

  Future<void> _handleDelete(AdminCategory category, int productCount) async {
    if (productCount > 0) {
      showAdminSnackBar(
        context,
        'Kategori "${category.name}" terkunci karena masih memiliki $productCount produk.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        title: Text('Hapus Kategori?', style: AppTypography.title),
        content: Text(
          'Kategori "${category.name}" akan dihapus permanen.',
          style: AppTypography.bodyMd,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Batal',
              style: AppTypography.label.copyWith(color: AppColors.mutedText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Hapus',
              style: AppTypography.label.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final error = await _viewModel.deleteCategory(category.id);
      if (mounted) {
        showAdminSnackBar(
          context,
          error ?? 'Kategori "${category.name}" dihapus.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final categories = _viewModel.filteredCategories;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.screenTop,
                      AppSpacing.screenHorizontal,
                      14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Kategori',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.h1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            AdminHeaderAddButton(
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.adminCategoryForm),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AdminSearchField(
                          hintText: 'Cari nama kategori...',
                          onChanged: _viewModel.setSearchQuery,
                        ),
                        const SizedBox(height: 14),
                        const AdminInfoBanner(
                          message:
                              'Kategori yang masih memiliki produk terkunci dan tidak dapat dihapus.',
                        ),
                      ],
                    ),
                  ),
                  if (_viewModel.isSyncing)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        0,
                        AppSpacing.screenHorizontal,
                        10,
                      ),
                      child: LinearProgressIndicator(
                        minHeight: 2.5,
                        semanticsLabel: 'Menyinkronkan kategori',
                        color: AppColors.primaryCta,
                        backgroundColor: AppColors.secondaryTint,
                      ),
                    ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primaryCta,
                      onRefresh: _viewModel.refreshData,
                      child: categories.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height: 220,
                                  child: Center(
                                    child: Text(
                                      'Kategori tidak ditemukan.',
                                      style: AppTypography.bodyMd.copyWith(
                                        color: AppColors.mutedText,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screenHorizontal,
                                2,
                                AppSpacing.screenHorizontal,
                                AppSpacing.lg,
                              ),
                              itemCount: categories.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final cat = categories[index];
                                final count = _viewModel.productCountFor(cat.id);
                                final canDelete = count == 0;
                                final hasImageUrl = cat.imageUrl != null &&
                                    cat.imageUrl!.trim().isNotEmpty;

                                return AdminSurfaceCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          color: AppColors.secondaryTint,
                                          borderRadius: BorderRadius.circular(
                                            AppSpacing.radiusMd,
                                          ),
                                        ),
                                        child: hasImageUrl
                                            ? HakandoNetworkImage(
                                                imageUrl: cat.imageUrl,
                                                fallbackAsset:
                                                    'assets/icons/ic_cat_makanan.svg',
                                                width: 52,
                                                height: 52,
                                                fit: BoxFit.cover,
                                                fallbackPadding:
                                                    const EdgeInsets.all(12),
                                                fallbackColorFilter:
                                                    const ColorFilter.mode(
                                                  AppColors.primaryCta,
                                                  BlendMode.srcIn,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.grid_view_rounded,
                                                color: AppColors.primaryCta,
                                                size: 22,
                                              ),
                                      ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            cat.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.title.copyWith(
                                              fontSize: 15.5,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            cat.description,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.captionSmall
                                                .copyWith(
                                              color: AppColors.mutedText,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              AdminPillBadge(
                                                label: '$count Produk',
                                                backgroundColor:
                                                    AppColors.secondaryTint,
                                                foregroundColor:
                                                    AppColors.primaryCta,
                                              ),
                                              AdminPillBadge(
                                                label: cat.isActive
                                                    ? 'Aktif'
                                                    : 'Nonaktif',
                                                backgroundColor: cat.isActive
                                                    ? AppColors.successTint
                                                    : AdminPillBadge.neutralBg,
                                                foregroundColor: cat.isActive
                                                    ? AppColors.successDark
                                                    : AppColors.mutedText,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    HakandoTapScale(
                                      pressedScale: 0.92,
                                      semanticLabel: 'Ubah ${cat.name}',
                                      borderRadius: BorderRadius.circular(11),
                                      onTap: () =>
                                          Navigator.of(context).pushNamed(
                                        AppRoutes.adminCategoryForm,
                                        arguments: AdminCategoryFormArguments(
                                          category: cat,
                                        ),
                                      ),
                                      child: Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: AppColors.secondaryTint,
                                          borderRadius:
                                              BorderRadius.circular(11),
                                        ),
                                        child: const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                          color: AppColors.primaryCta,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    HakandoTapScale(
                                      pressedScale: 0.92,
                                      semanticLabel: 'Hapus ${cat.name}',
                                      borderRadius: BorderRadius.circular(11),
                                      onTap: () => _handleDelete(cat, count),
                                      child: Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: canDelete
                                              ? AppColors.dangerTint
                                              : AdminPillBadge.neutralBg,
                                          borderRadius:
                                              BorderRadius.circular(11),
                                        ),
                                        child: Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                          color: canDelete
                                              ? AppColors.dangerDark
                                              : AppColors.mutedText,
                                        ),
                                      ),
                                    ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: const AdminBottomNav(currentIndex: 2),
          );
        },
      ),
    );
  }
}