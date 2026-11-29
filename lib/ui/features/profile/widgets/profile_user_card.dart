import 'package:flutter/material.dart';

import '../../../../domain/models/user_profile.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class ProfileUserCard extends StatelessWidget {
  const ProfileUserCard({
    super.key,
    required this.profile,
    required this.onEditTap,
  });

  final UserProfile profile;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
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
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.secondaryTint,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.warmBorder, width: 1.5),
            ),
            child: profile.avatarUrl != null
                ? Image.network(
                    profile.avatarUrl!,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Text(
                      profile.initials,
                      style: AppTypography.h2.copyWith(
                        color: AppColors.primaryCta,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                : Text(
                    profile.initials,
                    style: AppTypography.h2.copyWith(
                      color: AppColors.primaryCta,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMd.copyWith(
                    fontSize: 13,
                    color: AppColors.mutedText,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryTint,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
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
                      Text(
                        profile.membershipLabel,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.primaryCta,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
            child: InkWell(
              onTap: onEditTap,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
                  border: Border.all(color: AppColors.warmBorder),
                ),
                child: const Icon(
                  Icons.edit_outlined,
                  size: 19,
                  color: AppColors.primaryCta,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}