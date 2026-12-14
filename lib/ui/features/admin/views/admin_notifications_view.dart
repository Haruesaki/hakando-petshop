import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/admin_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_inbox_view_model.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A09 - Notifikasi Toko Admin Hakando.
class AdminNotificationsView extends StatefulWidget {
  const AdminNotificationsView({super.key, this.viewModel});

  final AdminInboxViewModel? viewModel;

  @override
  State<AdminNotificationsView> createState() => _AdminNotificationsViewState();
}

class _AdminNotificationsViewState extends State<AdminNotificationsView> {
  late final AdminInboxViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminInboxViewModel();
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

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final items = _viewModel.filteredNotifications;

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
                    child: AdminBackHeader(
                      title: 'Notifikasi',
                      trailing: HakandoTapScale(
                        pressedScale: 0.95,
                        onTap: () async {
                          await _viewModel.markAllNotificationsRead();
                          if (!context.mounted) return;
                          final err = _viewModel.lastError;
                          showAdminSnackBar(
                            context,
                            err ?? 'Semua notifikasi ditandai sudah dibaca.',
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Text(
                            'Baca Semua',
                            style: AppTypography.label.copyWith(
                              color: AppColors.primaryCta,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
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
                        semanticsLabel: 'Menyinkronkan notifikasi',
                        color: AppColors.primaryCta,
                        backgroundColor: AppColors.secondaryTint,
                      ),
                    ),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenHorizontal,
                      ),
                      children: [
                        AdminFilterPill(
                          label:
                              'Semua (${_viewModel.totalNotificationCount})',
                          isSelected: _viewModel.notificationFilter ==
                              AdminNotificationFilter.semua,
                          onTap: () => _viewModel
                              .setNotificationFilter(AdminNotificationFilter.semua),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label:
                              'Belum Dibaca (${_viewModel.unreadNotificationCount})',
                          isSelected: _viewModel.notificationFilter ==
                              AdminNotificationFilter.belumDibaca,
                          onTap: () => _viewModel.setNotificationFilter(
                            AdminNotificationFilter.belumDibaca,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Stok',
                          isSelected: _viewModel.notificationFilter ==
                              AdminNotificationFilter.stok,
                          onTap: () => _viewModel
                              .setNotificationFilter(AdminNotificationFilter.stok),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Pesanan',
                          isSelected: _viewModel.notificationFilter ==
                              AdminNotificationFilter.pesanan,
                          onTap: () => _viewModel.setNotificationFilter(
                            AdminNotificationFilter.pesanan,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Produk',
                          isSelected: _viewModel.notificationFilter ==
                              AdminNotificationFilter.produk,
                          onTap: () => _viewModel.setNotificationFilter(
                            AdminNotificationFilter.produk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primaryCta,
                      onRefresh: _viewModel.refreshData,
                      child: items.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height: 220,
                                  child: Center(
                                    child: Text(
                                      'Tidak ada notifikasi pada filter ini.',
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
                                0,
                                AppSpacing.screenHorizontal,
                                AppSpacing.lg,
                              ),
                              itemCount: items.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final notif = items[index];
                                final isUnread = !notif.isRead;

                                return InkWell(
                                  onTap: () async {
                                    await _viewModel
                                        .markNotificationRead(notif.id);
                                    if (!context.mounted) return;
                                    final err = _viewModel.lastError;
                                    if (err != null) {
                                      showAdminSnackBar(context, err);
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusLg),
                                child: AdminSurfaceCard(
                                  borderColor: isUnread
                                      ? AppColors.primary
                                      : AppColors.warmBorder,
                                  borderWidth: isUnread ? 1.35 : 1.0,
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: AppColors.secondaryTint,
                                          borderRadius: BorderRadius.circular(
                                            AppSpacing.radiusMd,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.notifications_none_rounded,
                                          color: AppColors.primaryCta,
                                          size: 21,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                if (isUnread) ...[
                                                  Container(
                                                    width: 8,
                                                    height: 8,
                                                    decoration:
                                                        const BoxDecoration(
                                                      color:
                                                          AppColors.primaryCta,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                Expanded(
                                                  child: Text(
                                                    notif.title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: AppTypography
                                                        .bodySemiBold
                                                        .copyWith(fontSize: 14.5),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              notif.body,
                                              style: AppTypography.caption
                                                  .copyWith(
                                                color: AppColors.mutedText,
                                                fontWeight: FontWeight.w500,
                                                height: 1.35,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              notif.timeLabel,
                                              style: AppTypography.captionSmall
                                                  .copyWith(
                                                color: AppColors.mutedText,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Hapus notifikasi',
                                        onPressed: () async {
                                          await _viewModel
                                              .deleteNotification(notif.id);
                                          if (!context.mounted) return;
                                          final err = _viewModel.lastError;
                                          showAdminSnackBar(
                                            context,
                                            err ?? 'Notifikasi dihapus.',
                                          );
                                        },
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 19,
                                          color: AppColors.mutedText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}