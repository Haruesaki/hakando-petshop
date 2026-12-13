import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../domain/models/catalog_models.dart';
import '../../../../domain/models/chat_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../../cart/widgets/checkout_option_sheets.dart';
import '../view_models/chat_room_view_model.dart';
import '../widgets/chat_message_bubble.dart';

/// Layar 11 - Chat Seller.
class ChatRoomView extends StatefulWidget {
  const ChatRoomView({
    super.key,
    this.viewModel,
    this.threadId = 'thread-seller',
    this.initialProduct,
    this.orderId,
  });

  final ChatRoomViewModel? viewModel;
  final String threadId;
  final ProductItem? initialProduct;
  final String? orderId;

  @override
  State<ChatRoomView> createState() => _ChatRoomViewState();
}

class _ChatRoomViewState extends State<ChatRoomView> {
  late final ChatRoomViewModel _viewModel;
  late final bool _ownsViewModel;
  late final TextEditingController _messageController;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        ChatRoomViewModel(
          threadId: widget.threadId,
          initialProduct: widget.initialProduct,
          orderId: widget.orderId,
        );
    _messageController = TextEditingController();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  void _sendCurrentText() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.selectionClick();
    _viewModel.sendMessage(text);
    _messageController.clear();
    _scrollToBottom();
  }

  void _sendQuickReply(String reply) {
    HapticFeedback.selectionClick();
    _viewModel.sendQuickReply(reply);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      final target = _scrollController.position.maxScrollExtent;
      if (disableAnimations) {
        _scrollController.jumpTo(target);
      } else {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _openAttachProductSheet() async {
    final products = _viewModel.attachableProducts;
    final selected = await showModalBottomSheet<ProductItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HakandoSheetHeader(title: 'Lampirkan Produk'),
                const SizedBox(height: AppSpacing.md),
                for (final product in products.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: HakandoTapScale(
                      pressedScale: 0.98,
                      semanticLabel: 'Kirim kartu produk ${product.name}',
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      onTap: () => Navigator.of(sheetContext).pop(product),
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          border: Border.all(color: AppColors.warmBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    style: AppTypography.bodySemiBold,
                                  ),
                                  Text(
                                    product.formattedPrice,
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.primaryCta,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.send_rounded,
                              size: 18,
                              color: AppColors.primaryCta,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null) {
      _viewModel.sendMessage(
        'Kak, saya ingin bertanya tentang ${selected.name}.',
        attachedProduct: selected,
      );
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final thread = _viewModel.thread;
          final messages = _viewModel.messages;
          final pinnedProduct = _viewModel.pinnedProduct;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ChatRoomHeader(
                  thread: thread,
                  onBackTap: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      14,
                      AppSpacing.screenHorizontal,
                      12,
                    ),
                    children: [
                      if (pinnedProduct != null) ...[
                        _PinnedProductBanner(
                          product: pinnedProduct,
                          onAskTap: () {
                            _viewModel.askAboutPinnedProduct();
                            _scrollToBottom();
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryTint,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusFull,
                            ),
                          ),
                          child: Text(
                            'Hari Ini',
                            style: AppTypography.captionSmall.copyWith(
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (int i = 0; i < messages.length; i++) ...[
                        if (i == messages.length - 1 &&
                            messages[i].sender == ChatMessageSender.seller)
                          Semantics(
                            container: true,
                            liveRegion: true,
                            child: ChatMessageBubble(message: messages[i]),
                          )
                        else
                          ChatMessageBubble(message: messages[i]),
                        if (i < messages.length - 1) const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontal,
                  ),
                  child: Row(
                    children: [
                      for (int index = 0;
                          index < _viewModel.quickReplies.length;
                          index++) ...[
                        _QuickReplyChip(
                          label: _viewModel.quickReplies[index],
                          onTap: () => _sendQuickReply(
                            _viewModel.quickReplies[index],
                          ),
                        ),
                        if (index < _viewModel.quickReplies.length - 1)
                          const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                _ChatComposerBar(
                  controller: _messageController,
                  onAttachTap: _openAttachProductSheet,
                  onSendTap: _sendCurrentText,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChatRoomHeader extends StatelessWidget {
  const _ChatRoomHeader({
    required this.thread,
    required this.onBackTap,
  });

  final ChatThread thread;
  final VoidCallback onBackTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.warmBorder),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal - 4,
            8,
            AppSpacing.screenHorizontal,
            10,
          ),
          child: Row(
            children: [
              Tooltip(
                excludeFromSemantics: true,
                message: 'Kembali',
                child: HakandoTapScale(
                  pressedScale: 0.92,
                  semanticLabel: 'Kembali ke daftar chat',
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  onTap: onBackTap,
                  child: SizedBox(
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    child: Center(
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.warmBorder),
                        ),
                        child: Center(
                          child: SvgPicture.asset(
                            'assets/icons/ic_arrow_left.svg',
                            width: 18,
                            height: 18,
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
              ExcludeSemantics(
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryTint,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.warmBorder),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: Image.asset(
                            'assets/images/logo_hakando.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      if (thread.isOnline)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.surface,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        thread.title,
                        maxLines: MediaQuery.textScalerOf(context).scale(1) >=
                                1.5
                            ? 2
                            : 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySemiBold,
                      ),
                    ),
                    Text(
                      thread.responseHint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.captionSmall.copyWith(
                        color: thread.isOnline
                            ? AppColors.successDark
                            : AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinnedProductBanner extends StatelessWidget {
  const _PinnedProductBanner({
    required this.product,
    required this.onAskTap,
  });

  final ProductItem product;
  final VoidCallback onAskTap;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    final tagPill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.secondaryTint,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      ),
      child: Text(
        'Tanya Produk',
        style: AppTypography.captionSmall.copyWith(
          color: AppColors.primaryDark,
        ),
      ),
    );

    return HakandoTapScale(
      pressedScale: 0.985,
      semanticLabel:
          'Tanya seller tentang ${product.name}, harga ${product.formattedPrice}',
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onAskTap,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: AppColors.warmBorder),
          boxShadow: const [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/ic_promo_paw.svg',
                    width: 22,
                    height: 22,
                    colorFilter: const ColorFilter.mode(
                      AppColors.primary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(color: AppColors.ink),
                  ),
                  Text(
                    product.formattedPrice,
                    style: AppTypography.label.copyWith(
                      color: AppColors.primaryCta,
                    ),
                  ),
                  if (isLargeText) ...[
                    const SizedBox(height: 6),
                    tagPill,
                  ],
                ],
              ),
            ),
            if (!isLargeText) ...[
              const SizedBox(width: 8),
              tagPill,
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickReplyChip extends StatelessWidget {
  const _QuickReplyChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HakandoTapScale(
      pressedScale: 0.96,
      semanticLabel: 'Balas cepat: $label',
      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSpacing.minTouchTarget,
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              border: Border.all(color: AppColors.warmBorder),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatComposerBar extends StatelessWidget {
  const _ChatComposerBar({
    required this.controller,
    required this.onAttachTap,
    required this.onSendTap,
  });

  final TextEditingController controller;
  final VoidCallback onAttachTap;
  final VoidCallback onSendTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.warmBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.bottomNavShadow,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal - 4,
            10,
            AppSpacing.screenHorizontal - 4,
            10,
          ),
          child: Row(
            children: [
              Tooltip(
                excludeFromSemantics: true,
                message: 'Lampirkan produk',
                child: HakandoTapScale(
                  pressedScale: 0.92,
                  semanticLabel: 'Lampirkan produk ke chat',
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  onTap: onAttachTap,
                  child: SizedBox(
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    child: Center(
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryTint,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.warmBorder),
                        ),
                        child: Center(
                          child: SvgPicture.asset(
                            'assets/icons/ic_plus.svg',
                            width: 18,
                            height: 18,
                            colorFilter: const ColorFilter.mode(
                              AppColors.primaryDark,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: Center(
                    heightFactor: 1.0,
                    child: Semantics(
                      label: 'Tulis pesan untuk seller',
                      child: TextField(
                        controller: controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => onSendTap(),
                        style: AppTypography.bodyMd,
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: 'Tulis pesan untuk seller...',
                          hintStyle: AppTypography.bodyMd.copyWith(
                            color: AppColors.mutedText,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Tooltip(
                excludeFromSemantics: true,
                message: 'Kirim pesan',
                child: HakandoTapScale(
                  pressedScale: 0.92,
                  semanticLabel: 'Kirim pesan',
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  onTap: onSendTap,
                  child: SizedBox(
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    child: Center(
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryCta,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: SvgPicture.asset(
                            'assets/icons/ic_send.svg',
                            width: 18,
                            height: 18,
                            colorFilter: const ColorFilter.mode(
                              AppColors.onCta,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
