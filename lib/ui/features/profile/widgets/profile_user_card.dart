import 'package:flutter/material.dart';

import '../../../../domain/models/user_profile.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Avatar lingkaran profil pelanggan dengan gambar jaringan Web-safe dan fallback inisial.
class ProfileAvatarCircle extends StatelessWidget {
  const ProfileAvatarCircle({
    super.key,
    required this.profile,
    this.size = 64,
  });

  final UserProfile profile;
  final double size;

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = profile.avatarUrl?.trim();
    final hasAvatar = trimmedUrl != null && trimmedUrl.isNotEmpty;
    final initialsText = Text(
      profile.initials,
      style: AppTypography.h2.copyWith(
        color: AppColors.primaryCta,
        fontWeight: FontWeight.w500,
      ),
    );

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.secondaryTint,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.warmBorder, width: 1.5),
      ),
      child: hasAvatar
          ? HakandoNetworkImage(
              imageUrl: trimmedUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              borderRadius: BorderRadius.circular(size / 2),
              semanticLabel: 'Foto profil ${profile.name}',
              fallbackWidget: Center(child: initialsText),
            )
          : ExcludeSemantics(child: initialsText),
    );
  }
}

class ProfileUserCard extends StatelessWidget {
  const ProfileUserCard({
    super.key,
    required this.profile,
    required this.onEditTap,
    this.isOffline = false,
    this.isVerifiedOnline = false,
  });

  final UserProfile profile;
  final VoidCallback onEditTap;
  final bool isOffline;
  final bool isVerifiedOnline;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final statusLabel = isOffline
        ? 'Offline'
        : (isVerifiedOnline ? 'Terverifikasi' : 'Menunggu');
    final statusIcon = isOffline
        ? Icons.cloud_off_rounded
        : (isVerifiedOnline
            ? Icons.verified_user_outlined
            : Icons.hourglass_top_rounded);
    final statusBg =
        isOffline ? AppColors.dangerTint : AppColors.successTint;
    final statusFg =
        isOffline ? AppColors.dangerDark : AppColors.successDark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.warmBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ProfileAvatarCircle(profile: profile),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  maxLines: isLargeText ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email.isEmpty ? 'Email belum tersedia' : profile.email,
                  maxLines: isLargeText ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMd.copyWith(
                    fontSize: 13,
                    color: AppColors.mutedText,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    MergeSemantics(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryTint,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusFull),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.pets_rounded,
                              size: 13,
                              color: AppColors.primaryCta,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                profile.membershipLabel,
                                maxLines: isLargeText ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.primaryCta,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      child: Semantics(
                        key: ValueKey(statusLabel),
                        label: 'Status akun: $statusLabel',
                        excludeSemantics: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusFull,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                statusIcon,
                                size: 12,
                                color: statusFg,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  statusLabel,
                                  maxLines: isLargeText ? 2 : 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.captionSmall.copyWith(
                                    color: statusFg,
                                    fontWeight: FontWeight.w700,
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
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Tooltip(
            excludeFromSemantics: true,
            message: 'Edit Profil',
            child: HakandoTapScale(
              pressedScale: 0.92,
              semanticLabel: 'Edit Profil',
              semanticHint:
                  isOffline ? 'Terkunci saat mode offline' : null,
              onTap: onEditTap,
              child: SizedBox(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                child: Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm + 2),
                      border: Border.all(color: AppColors.warmBorder),
                    ),
                    child: Icon(
                      isOffline
                          ? Icons.lock_outline_rounded
                          : Icons.edit_outlined,
                      size: 19,
                      color: isOffline
                          ? AppColors.mutedText
                          : AppColors.primaryCta,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
