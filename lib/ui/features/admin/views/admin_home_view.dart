import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/admin_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_dashboard_view_model.dart';
import '../widgets/admin_bottom_nav.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A01 - Beranda Admin Toko Hakando.
class AdminHomeView extends StatefulWidget {
  const AdminHomeView({super.key, this.viewModel});

  final AdminDashboardViewModel? viewModel;

  @override
  State<AdminHomeView> createState() => _AdminHomeViewState();
}

class _AdminHomeViewState extends State<AdminHomeView> {
  late final AdminDashboardViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminDashboardViewModel();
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

  Future<void> _showQuickStockDialog(AdminProduct product) async {
    final rawStock = await showDialog<String>(
      context: context,
      builder: (_) => _QuickStockDialog(product: product),
    );

    if (rawStock == null) return;
    final parsed = int.tryParse(rawStock.trim());
    if (parsed != null && parsed >= 0) {
      final ok = await _viewModel.updateStock(product.id, parsed);
      if (mounted) {
        showAdminSnackBar(
          context,
          ok
              ? 'Stok ${product.name} diperbarui menjadi $parsed.'
              : (_viewModel.lastError ?? 'Gagal memperbarui stok.'),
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
          final lowStocks = _viewModel.lowStockProducts;
          final activities = _viewModel.recentActivities;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: RefreshIndicator(
                color: AppColors.primaryCta,
                onRefresh: _viewModel.refreshData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.screenTop,
                    AppSpacing.screenHorizontal,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_viewModel.isSyncing)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: LinearProgressIndicator(
                            minHeight: 2.5,
                            semanticsLabel: 'Menyinkronkan data toko',
                            color: AppColors.primaryCta,
                            backgroundColor: AppColors.secondaryTint,
                          ),
                        ),
                      // Header Beranda + Badge Admin Toko + Chat & Notifikasi
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 10,
                                runSpacing: 6,
                                children: [
                                  Text('Beranda', style: AppTypography.h1),
                                  const AdminPillBadge(
                                    label: 'Admin Toko',
                                    backgroundColor: AppColors.secondaryTint,
                                    foregroundColor: AppColors.primaryCta,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Halo, Admin! Pantau toko hari ini.',
                                style: AppTypography.bodyMd.copyWith(
                                  fontSize: 13.5,
                                  color: AppColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AdminHeaderIconButton(
                          icon: Icons.chat_bubble_outline_rounded,
                          tooltip: 'Chat Pembeli',
                          badgeCount: _viewModel.unreadChatCount,
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.adminChats),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AdminHeaderIconButton(
                          icon: Icons.notifications_none_rounded,
                          tooltip: 'Notifikasi Toko',
                          badgeCount: _viewModel.unreadNotificationCount,
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.adminNotifications),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Grid KPI 2x2
                    Row(
                      children: [
                        Expanded(
                          child: _KpiCard(
                            iconBg: AppColors.secondaryTint,
                            iconColor: AppColors.primaryCta,
                            badgeLabel: '+4 baru',
                            badgeBg: AppColors.successTint,
                            badgeFg: AppColors.successDark,
                            value: '${_viewModel.activeProductCount}',
                            label: 'Produk Aktif',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminProducts),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            iconBg: AppColors.dangerTint,
                            iconColor: AppColors.dangerDark,
                            badgeLabel: 'Perlu Cek',
                            badgeBg: AppColors.dangerTint,
                            badgeFg: AppColors.dangerDark,
                            value: '${_viewModel.lowStockCount}',
                            label: 'Stok Menipis',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminProducts),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _KpiCard(
                            iconBg: AppColors.secondaryTint,
                            iconColor: AppColors.primaryCta,
                            badgeLabel: 'Aktif',
                            badgeBg: AppColors.secondaryTint,
                            badgeFg: AppColors.primaryCta,
                            value: '${_viewModel.totalCategoryCount}',
                            label: 'Total Kategori',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminCategories),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            iconBg: AppColors.secondaryTint,
                            iconColor: AppColors.primaryCta,
                            badgeLabel: 'Dikemas',
                            badgeBg: AppColors.secondaryTint,
                            badgeFg: AppColors.primaryCta,
                            value: '${_viewModel.packingOrderCount}',
                            label: 'Perlu Diproses',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminOrders),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Tombol Aksi Cepat
                    Row(
                      children: [
                        Expanded(
                          child: HakandoTapScale(
                            pressedScale: 0.97,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminProductForm),
                            child: Container(
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.primaryCta,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '+ Tambah Produk',
                                    style: AppTypography.buttonPrimary.copyWith(
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: HakandoTapScale(
                            pressedScale: 0.97,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminCategoryForm),
                            child: Container(
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                                border: Border.all(color: AppColors.warmBorder),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '+ Tambah Kategori',
                                    style: AppTypography.buttonPrimary.copyWith(
                                      fontSize: 14,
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
                    const SizedBox(height: AppSpacing.sectionGap),

                    // Peringatan Stok Menipis
                    _SectionHeader(
                      title: 'Peringatan Stok Menipis',
                      actionLabel: 'Kelola >',
                      onActionTap: () => Navigator.of(context)
                          .pushReplacementNamed(AppRoutes.adminProducts),
                    ),
                    const SizedBox(height: 10),
                    AdminSurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 6,
                      ),
                      child: lowStocks.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Text(
                                'Semua stok produk dalam kondisi aman.',
                                style: AppTypography.bodyMd.copyWith(
                                  fontSize: 13.5,
                                  color: AppColors.mutedText,
                                ),
                              ),
                            )
                          : Column(
                              children: [
                                for (int i = 0; i < lowStocks.length; i++) ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                lowStocks[i].name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style:
                                                    AppTypography.bodySemiBold,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'SKU: ${lowStocks[i].sku}',
                                                style: AppTypography
                                                    .captionSmall
                                                    .copyWith(
                                                  color: AppColors.mutedText,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        AdminPillBadge(
                                          label: 'Sisa ${lowStocks[i].stock}',
                                          backgroundColor: AppColors.dangerTint,
                                          foregroundColor: AppColors.dangerDark,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        AdminPillBadge(
                                          label: 'Atur',
                                          backgroundColor:
                                              AppColors.secondaryTint,
                                          foregroundColor: AppColors.primaryCta,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 5,
                                          ),
                                          onTap: () => _showQuickStockDialog(
                                            lowStocks[i],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (i < lowStocks.length - 1)
                                    const Divider(
                                      height: 1,
                                      color: AppColors.divider,
                                    ),
                                ],
                              ],
                            ),
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),

                    // Aktivitas Terbaru
                    _SectionHeader(
                      title: 'Aktivitas Terbaru',
                      actionLabel: 'Riwayat >',
                      onActionTap: () => Navigator.of(context)
                          .pushReplacementNamed(AppRoutes.adminProfile),
                    ),
                    const SizedBox(height: 10),
                    AdminSurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 12,
                      ),
                      child: activities.isEmpty
                          ? Text(
                              'Belum ada aktivitas terbaru.',
                              style: AppTypography.bodyMd.copyWith(
                                fontSize: 13.5,
                                color: AppColors.mutedText,
                              ),
                            )
                          : Column(
                              children: [
                                for (int i = 0; i < activities.length; i++) ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          activities[i].summary,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.label.copyWith(
                                            color: AppColors.ink,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        activities[i].timeLabel,
                                        style: AppTypography.captionSmall
                                            .copyWith(
                                          color: AppColors.mutedText,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (i < activities.length - 1)
                                    const SizedBox(height: 10),
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
            ),
            bottomNavigationBar: const AdminBottomNav(currentIndex: 0),
          );
        },
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.iconBg,
    required this.iconColor,
    required this.badgeLabel,
    required this.badgeBg,
    required this.badgeFg,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final Color iconBg;
  final Color iconColor;
  final String badgeLabel;
  final Color badgeBg;
  final Color badgeFg;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HakandoTapScale(
      pressedScale: 0.97,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      onTap: onTap,
      child: AdminSurfaceCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Icon(
                    Icons.inventory_2_outlined,
                    size: 18,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: AdminPillBadge(
                      label: badgeLabel,
                      backgroundColor: badgeBg,
                      foregroundColor: badgeFg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: AppTypography.h1.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onActionTap,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onActionTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.title.copyWith(fontSize: 16.5),
          ),
        ),
        const SizedBox(width: 8),
        HakandoTapScale(
          pressedScale: 0.95,
          onTap: onActionTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              actionLabel,
              style: AppTypography.label.copyWith(
                color: AppColors.primaryCta,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickStockDialog extends StatefulWidget {
  const _QuickStockDialog({required this.product});

  final AdminProduct product;

  @override
  State<_QuickStockDialog> createState() => _QuickStockDialogState();
}

class _QuickStockDialogState extends State<_QuickStockDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: '${widget.product.stock}');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      title: Text('Atur Stok', style: AppTypography.title),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.product.name, style: AppTypography.bodySemiBold),
              const SizedBox(height: 4),
              Text(
                'SKU: ${widget.product.sku}',
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.mutedText,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Jumlah Stok Baru',
                  filled: true,
                  fillColor: AppColors.canvas,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Batal',
            style: AppTypography.label.copyWith(color: AppColors.mutedText),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(
            'Simpan',
            style: AppTypography.label.copyWith(
              color: AppColors.primaryCta,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}