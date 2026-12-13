import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../../data/repositories/admin_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_inbox_view_model.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A11 - Ruang Balas Chat Pembeli untuk Admin Hakando.
class AdminChatRoomView extends StatefulWidget {
  const AdminChatRoomView({
    super.key,
    required this.threadId,
    this.viewModel,
  });

  final String threadId;
  final AdminInboxViewModel? viewModel;

  @override
  State<AdminChatRoomView> createState() => _AdminChatRoomViewState();
}

class _AdminChatRoomViewState extends State<AdminChatRoomView> {
  late final AdminInboxViewModel _viewModel;
  late final bool _ownsViewModel;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminInboxViewModel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _viewModel.markThreadRead(widget.threadId);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    if (_ownsViewModel) _viewModel.dispose();
    super.dispose();
  }

  void _sendMessage([String? presetText]) {
    final text = (presetText ?? _messageController.text).trim();
    if (text.isEmpty) return;
    _viewModel.sendReply(widget.threadId, text);
    if (presetText == null) {
      _messageController.clear();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final thread = _viewModel.getThreadById(widget.threadId);
          if (thread == null) {
            return const Scaffold(
              backgroundColor: AppColors.canvas,
              body: SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.screenHorizontal),
                  child: AdminBackHeader(title: 'Chat Pembeli'),
                ),
              ),
            );
          }

          final order = _viewModel.getOrderForThread(thread);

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
                    child: AdminBackHeader(title: thread.buyerName),
                  ),

                  // Banner pesanan terkait jika ada
                  if (order != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        0,
                        AppSpacing.screenHorizontal,
                        14,
                      ),
                      child: AdminSurfaceCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pesanan ${order.id} • ${order.status.label}',
                                    style: AppTypography.label.copyWith(
                                      color: AppColors.primaryCta,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    order.compactChatSubtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.captionSmall.copyWith(
                                      color: AppColors.mutedText,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            HakandoTapScale(
                              pressedScale: 0.94,
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.adminOrderDetail,
                                arguments: AdminOrderDetailArguments(
                                  orderId: order.id,
                                ),
                              ),
                              child: Text(
                                'Detail >',
                                style: AppTypography.label.copyWith(
                                  color: AppColors.primaryCta,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Daftar Bubble Chat + Balasan Cepat Admin
                  Expanded(
                    child: ListView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        2,
                        AppSpacing.screenHorizontal,
                        18,
                      ),
                      children: [
                        for (final msg in thread.messages) ...[
                          Align(
                            alignment: msg.isFromAdmin
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * 0.74,
                              ),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: msg.isFromAdmin
                                      ? AppColors.primaryCta
                                      : AppColors.surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: msg.isFromAdmin
                                      ? null
                                      : Border.all(color: AppColors.warmBorder),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      msg.text,
                                      style: AppTypography.bodyMd.copyWith(
                                        fontSize: 14.5,
                                        color: msg.isFromAdmin
                                            ? AppColors.onCta
                                            : AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      msg.isFromAdmin
                                          ? '${msg.timeLabel} • Admin'
                                          : msg.timeLabel,
                                      style:
                                          AppTypography.captionSmall.copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: msg.isFromAdmin
                                            ? AppColors.onCta
                                                .withValues(alpha: 0.85)
                                            : AppColors.mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          'Balasan Cepat Admin:',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.mutedText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AdminRepository.adminQuickReplies
                              .map(
                                (reply) => AdminPillBadge(
                                  label: reply,
                                  backgroundColor: AppColors.secondaryTint,
                                  foregroundColor: AppColors.primaryCta,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  onTap: () => _sendMessage(reply),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),

                  // Input Balasan Bawah
                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      10,
                      AppSpacing.screenHorizontal,
                      12,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(
                        top: BorderSide(color: AppColors.warmBorder),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(
                                color: AppColors.canvas,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusFull,
                                ),
                                border: Border.all(
                                  color: AppColors.inputBorder,
                                  width: 1.2,
                                ),
                              ),
                              child: TextField(
                                controller: _messageController,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _sendMessage(),
                                style: AppTypography.bodyMd.copyWith(
                                  fontSize: 14,
                                ),
                                cursorColor: AppColors.primaryCta,
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  hintText: 'Tulis balasan ke pembeli...',
                                  hintStyle: AppTypography.bodyMd.copyWith(
                                    fontSize: 14,
                                    color: AppColors.mutedText,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          HakandoTapScale(
                            pressedScale: 0.92,
                            semanticLabel: 'Kirim balasan',
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusFull,
                            ),
                            onTap: () => _sendMessage(),
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryCta,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.send_rounded,
                                size: 20,
                                color: AppColors.onCta,
                              ),
                            ),
                          ),
                        ],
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