import 'package:flutter/material.dart';

import '../../../../domain/models/chat_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Baris thread percakapan sesuai komponen `Chat / ThreadRow` pada Figma.
class ChatThreadRow extends StatelessWidget {
  const ChatThreadRow({
    super.key,
    required this.thread,
    required this.onTap,
  });

  final ChatThread thread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final isUnread = thread.unreadCount > 0;
    final semanticSummary = [
      thread.title,
      if (thread.roleTag != null) thread.roleTag!,
      thread.lastMessage,
      thread.lastTimeLabel,
      if (isUnread) '${thread.unreadCount} pesan belum dibaca',
      if (thread.isOnline) 'Online',
    ].join(', ');

    return HakandoTapScale(
      pressedScale: 0.985,
      semanticLabel: semanticSummary,
      onTap: onTap,
      child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          color: AppColors.surface,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.secondaryTint,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.warmBorder),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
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
                          width: 11,
                          height: 11,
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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          thread.title,
                          maxLines: isLargeText ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySemiBold,
                        ),
                        if (thread.roleTag != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.secondaryTint,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusFull,
                              ),
                            ),
                            child: Text(
                              thread.roleTag!,
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      thread.lastMessage,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color:
                            isUnread ? AppColors.ink : AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    thread.lastTimeLabel,
                    style: AppTypography.captionSmall.copyWith(
                      color:
                          isUnread ? AppColors.primaryCta : AppColors.mutedText,
                    ),
                  ),
                  if (isUnread) ...[
                    const SizedBox(height: 6),
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryCta,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusFull,
                        ),
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        heightFactor: 1.0,
                        child: Text(
                          '${thread.unreadCount}',
                          style: AppTypography.captionSmall.copyWith(
                            color: AppColors.onCta,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
  }
}
