import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/app_routes.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_back_app_bar.dart';
import '../../../core/widgets/hakando_filter_chip.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../../profile/widgets/profile_decor_background.dart';
import '../view_models/chat_list_view_model.dart';
import '../widgets/chat_thread_row.dart';

/// Layar 13 - Daftar Chat (`Pesan & Chat`).
class ChatListView extends StatefulWidget {
  const ChatListView({super.key, this.viewModel});

  final ChatListViewModel? viewModel;

  @override
  State<ChatListView> createState() => _ChatListViewState();
}

class _ChatListViewState extends State<ChatListView> {
  late final ChatListViewModel _viewModel;
  late final bool _ownsViewModel;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? ChatListViewModel();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final threads = _viewModel.threads;
          final unreadCount = _viewModel.unreadThreadCount;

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
                        const HakandoBackAppBar(title: 'Pesan & Chat'),
                        const SizedBox(height: 10),
                        Container(
                          constraints: const BoxConstraints(
                            minHeight: AppSpacing.minTouchTarget,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusMd,
                            ),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              ExcludeSemantics(
                                child: SvgPicture.asset(
                                  'assets/icons/ic_search.svg',
                                  width: 18,
                                  height: 18,
                                  colorFilter: const ColorFilter.mode(
                                    AppColors.mutedText,
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Semantics(
                                  label: 'Cari percakapan atau produk',
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: _viewModel.updateSearchQuery,
                                    textInputAction: TextInputAction.search,
                                    style: AppTypography.bodyMd,
                                    decoration: InputDecoration(
                                      isDense: true,
                                      border: InputBorder.none,
                                      hintText: 'Cari percakapan atau produk...',
                                      hintStyle:
                                          AppTypography.bodyMd.copyWith(
                                        color: AppColors.mutedText,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (_viewModel.searchQuery.isNotEmpty)
                                HakandoTapScale(
                                  pressedScale: 0.9,
                                  semanticLabel: 'Bersihkan pencarian chat',
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusFull,
                                  ),
                                  onTap: () {
                                    _searchController.clear();
                                    _viewModel.updateSearchQuery('');
                                  },
                                  child: SizedBox(
                                    width: AppSpacing.minTouchTarget,
                                    height: AppSpacing.minTouchTarget,
                                    child: Center(
                                      child: SvgPicture.asset(
                                        'assets/icons/ic_close.svg',
                                        width: 16,
                                        height: 16,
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
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              HakandoFilterChip(
                                label: ChatListFilter.semua.label,
                                isSelected: _viewModel.selectedFilter ==
                                    ChatListFilter.semua,
                                onTap: () => _viewModel.selectFilter(
                                  ChatListFilter.semua,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              HakandoFilterChip(
                                label: unreadCount > 0
                                    ? 'Belum Dibaca ($unreadCount)'
                                    : 'Belum Dibaca',
                                isSelected: _viewModel.selectedFilter ==
                                    ChatListFilter.belumDibaca,
                                onTap: () => _viewModel.selectFilter(
                                  ChatListFilter.belumDibaca,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              HakandoFilterChip(
                                label: ChatListFilter.infoPesanan.label,
                                isSelected: _viewModel.selectedFilter ==
                                    ChatListFilter.infoPesanan,
                                onTap: () => _viewModel.selectFilter(
                                  ChatListFilter.infoPesanan,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (threads.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusLg,
                              ),
                              border: Border.all(
                                color: AppColors.warmBorder,
                              ),
                            ),
                            child: Semantics(
                              container: true,
                              liveRegion: true,
                              child: MergeSemantics(
                                child: Column(
                                  children: [
                                    Text(
                                      'Percakapan Tidak Ditemukan',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.title,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Coba kata kunci lain atau pilih filter Semua.',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodyMd.copyWith(
                                        color: AppColors.mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusLg,
                              ),
                              border: Border.all(color: AppColors.warmBorder),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.cardShadow,
                                  blurRadius: 16,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                for (int i = 0; i < threads.length; i++) ...[
                                  ChatThreadRow(
                                    thread: threads[i],
                                    onTap: () {
                                      final thread = threads[i];
                                      _viewModel.markThreadRead(thread.id);
                                      Navigator.of(context).pushNamed(
                                        AppRoutes.chatRoom,
                                        arguments: ChatRoomRouteArguments(
                                          threadId: thread.id,
                                          product: thread.pinnedProduct,
                                          orderId: thread.orderId,
                                        ),
                                      );
                                    },
                                  ),
                                  if (i < threads.length - 1)
                                    const Divider(
                                      height: 1,
                                      color: AppColors.divider,
                                    ),
                                ],
                              ],
                            ),
                          ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryTint,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusMd,
                            ),
                            border: Border.all(color: AppColors.warmBorder),
                          ),
                          child: Row(
                            children: [
                              ExcludeSemantics(
                                child: SvgPicture.asset(
                                  'assets/icons/ic_clock.svg',
                                  width: 15,
                                  height: 15,
                                  colorFilter: const ColorFilter.mode(
                                    AppColors.primaryDark,
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Jam layanan admin: 08.00 – 21.00 WIB',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                            ],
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
