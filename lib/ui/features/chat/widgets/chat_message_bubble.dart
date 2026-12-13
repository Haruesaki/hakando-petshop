import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../domain/models/chat_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Balon pesan sesuai komponen `Chat / Bubble` pada Figma Hakando.
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
  });

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isBuyer = message.sender == ChatMessageSender.buyer;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxBubbleWidth = math.min(screenWidth * 0.74, 290.0);

    final bgColor = isBuyer ? AppColors.primaryCta : AppColors.surface;
    final textColor = isBuyer ? AppColors.onCta : AppColors.ink;
    final timeColor = isBuyer ? AppColors.secondaryTint : AppColors.mutedText;
    final borderRadius = BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: Radius.circular(isBuyer ? 16 : 4),
      bottomRight: Radius.circular(isBuyer ? 4 : 16),
    );

    final statusSuffix = isBuyer ? ' ${message.isRead ? '✓✓' : '✓'}' : '';
    final readSemantic = isBuyer
        ? (message.isRead ? ', sudah dibaca' : ', terkirim')
        : '';
    final productSemantic = message.attachedProduct != null
        ? 'Lampiran produk: ${message.attachedProduct!.name} ${message.attachedProduct!.formattedPrice}. '
        : '';
    final senderLabel = isBuyer ? 'Anda' : 'Seller';

    return Semantics(
      label:
          '$senderLabel: $productSemantic${message.text}, pukul ${message.timeLabel}$readSemantic',
      excludeSemantics: true,
      child: Align(
        alignment: isBuyer ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxBubbleWidth),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: borderRadius,
              border: isBuyer ? null : Border.all(color: AppColors.warmBorder),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 12,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.attachedProduct != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: isBuyer
                          ? AppColors.primaryDark
                          : AppColors.secondaryTint,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Text(
                      '${message.attachedProduct!.name} • ${message.attachedProduct!.formattedPrice}',
                      style: AppTypography.captionSmall.copyWith(
                        color: isBuyer
                            ? AppColors.onCta
                            : AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
                Text(
                  message.text,
                  style: AppTypography.bodyMd.copyWith(color: textColor),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${message.timeLabel}$statusSuffix',
                    style: AppTypography.captionSmall.copyWith(
                      color: timeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
