import 'package:flutter/material.dart';

import '../../../../domain/models/user_profile.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

class ProfilePetsSection extends StatelessWidget {
  const ProfilePetsSection({
    super.key,
    required this.pets,
    required this.onAddTap,
    required this.onPetTap,
    this.isLocked = false,
  });

  final List<PetItem> pets;
  final VoidCallback onAddTap;
  final ValueChanged<PetItem> onPetTap;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Hewan Peliharaan Saya',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title.copyWith(fontSize: 15),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: HakandoTapScale(
                pressedScale: 0.94,
                semanticLabel: 'Tambah hewan peliharaan',
                semanticHint:
                    isLocked ? 'Terkunci saat mode offline' : null,
                onTap: onAddTap,
                borderRadius: BorderRadius.circular(AppSpacing.sm),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  child: Center(
                    widthFactor: 1.0,
                    heightFactor: 1.0,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '+ Tambah',
                        maxLines: isLargeText ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(
                          color: isLocked
                              ? AppColors.mutedText
                              : AppColors.primaryCta,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (pets.length <= 2 && !isLargeText)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < pets.length; i++) ...[
                  Expanded(
                    child: _PetCard(
                      pet: pets[i],
                      isLargeText: isLargeText,
                      onTap: () => onPetTap(pets[i]),
                    ),
                  ),
                  if (i < pets.length - 1) const SizedBox(width: 12),
                ],
              ],
            ),
          )
        else if (pets.length <= 2 && isLargeText)
          Column(
            children: [
              for (int i = 0; i < pets.length; i++) ...[
                _PetCard(
                  pet: pets[i],
                  isLargeText: isLargeText,
                  onTap: () => onPetTap(pets[i]),
                ),
                if (i < pets.length - 1) const SizedBox(height: 10),
              ],
            ],
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < pets.length; i++) ...[
                    SizedBox(
                      width: isLargeText ? 256 : 176,
                      child: _PetCard(
                        pet: pets[i],
                        isLargeText: isLargeText,
                        onTap: () => onPetTap(pets[i]),
                      ),
                    ),
                    if (i < pets.length - 1) const SizedBox(width: 12),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PetCard extends StatelessWidget {
  const _PetCard({
    required this.pet,
    required this.onTap,
    this.isLargeText = false,
  });

  final PetItem pet;
  final VoidCallback onTap;
  final bool isLargeText;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSpacing.radiusMd + 2);
    return HakandoTapScale(
      pressedScale: 0.96,
      borderRadius: radius,
      semanticLabel: '${pet.name}, ${pet.breed}',
      onTap: onTap,
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: AppColors.warmBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.secondaryTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.pets_rounded,
                  size: 18,
                  color: AppColors.primaryCta,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      pet.name,
                      maxLines: isLargeText ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      pet.breed,
                      maxLines: isLargeText ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColors.mutedText,
                        fontWeight: FontWeight.w500,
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
