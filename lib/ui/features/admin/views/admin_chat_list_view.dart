import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/admin_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_logo.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_inbox_view_model.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A10 - Daftar Chat Pembeli untuk Admin Hakando.
class AdminChatListView extends StatefulWidget {
  const AdminChatListView({super.key, this.viewModel});

  final AdminInboxViewModel? viewModel;

  @override
  State<AdminChatListView> createState() => _AdminChatListViewState();
}

class _AdminChatListViewState extends State<AdminChatListView> {
  late final AdminInboxViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminInboxViewModel();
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
          final chats = _viewModel.filteredChats;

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
                        const AdminBackHeader(title: 'Chat Pembeli'),
                        const SizedBox(height: 16),
                        AdminSearchField(
                          hintText: 'Cari nama pembeli atau nomor order...',
                          onChanged: _viewModel.setChatQuery,
                        ),
                      ],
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
                          label: 'Semua',
                          isSelected:
                              _viewModel.chatFilter == AdminChatFilter.semua,
                          onTap: () =>
                              _viewModel.setChatFilter(AdminChatFilter.semua),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label:
                              'Belum Dibaca (${_viewModel.unreadChatThreadCount})',
                          isSelected: _viewModel.chatFilter ==
                              AdminChatFilter.belumDibaca,
                          onTap: () => _viewModel
                              .setChatFilter(AdminChatFilter.belumDibaca),
                        ),
                        const SizedBox(width: 8),
                        AdminFilterPill(
                          label: 'Pesanan Aktif',
                          isSelected: _viewModel.chatFilter ==
                              AdminChatFilter.pesananAktif,
                          onTap: () => _viewModel
                              .setChatFilter(AdminChatFilter.pesananAktif),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: chats.isEmpty
                        ? Center(
                            child: Text(
                              'Belum ada percakapan pembeli.',
                              style: AppTypography.bodyMd.copyWith(
                                color: AppColors.mutedText,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.screenHorizontal,
                              0,
                              AppSpacing.screenHorizontal,
                              AppSpacing.lg,
                            ),
                            itemCount: chats.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final thread = chats[index];
                              return HakandoTapScale(
                                pressedScale: 0.98,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                                onTap: () {
                                  _viewModel.markThreadRead(thread.id);
                                  Navigator.of(context).pushNamed(
                                    AppRoutes.adminChatRoom,
                                    arguments: AdminChatRoomArguments(
                                      threadId: thread.id,
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusMd,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: AppColors.cardShadow,
                                        blurRadius: 8,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          Container(
                                            width: 46,
                                            height: 46,
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: AppColors.secondaryTint,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.warmBorder,
                                              ),
                                            ),
                                            child: ClipOval(
                                              child: Container(
                                                color: AppColors.surface,
                                                alignment: Alignment.center,
                                                child: const HakandoLogo(
                                                  size: 26,
                                                  excludeFromSemantics: true,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (thread.isOnline)
                                            Positioned(
                                              right: 0,
                                              bottom: 0,
                                              child: Container(
                                                width: 11,
                                                height: 11,
                                                decoration: BoxDecoration(
                                                  color: AppColors.success,
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: AppColors.surface,
                                                    width: 1.8,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    thread.buyerName,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: AppTypography
                                                        .bodySemiBold,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                AdminPillBadge(
                                                  label: thread.badgeLabel,
                                                  backgroundColor:
                                                      AppColors.secondaryTint,
                                                  foregroundColor:
                                                      AppColors.primaryCta,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              thread.lastMessage,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.caption
                                                  .copyWith(
                                                color: AppColors.mutedText,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            thread.lastTimeLabel,
                                            style: AppTypography.captionSmall
                                                .copyWith(
                                              color: AppColors.primaryCta,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          if (thread.unreadCount > 0)
                                            Container(
                                              width: 20,
                                              height: 20,
                                              alignment: Alignment.center,
                                              decoration: const BoxDecoration(
                                                color: AppColors.primaryCta,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Text(
                                                '${thread.unreadCount}',
                                                style: AppTypography
                                                    .captionSmall
                                                    .copyWith(
                                                  color: AppColors.onCta,
                                                  fontSize: 10.5,
                                                ),
                                              ),
                                            )
                                          else
                                            const SizedBox(height: 20),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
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