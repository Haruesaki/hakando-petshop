import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../domain/models/catalog_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Carousel banner promo hangat pada layar 05 - Beranda.
class HomePromoBanner extends StatefulWidget {
  const HomePromoBanner({
    super.key,
    required this.banners,
    required this.activeIndex,
    required this.onPageChanged,
    required this.onBannerTap,
  });

  final List<PromoBannerItem> banners;
  final int activeIndex;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<PromoBannerItem> onBannerTap;

  @override
  State<HomePromoBanner> createState() => _HomePromoBannerState();
}

class _HomePromoBannerState extends State<HomePromoBanner> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.activeIndex);
  }

  @override
  void didUpdateWidget(covariant HomePromoBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex &&
        _pageController.hasClients &&
        _pageController.page?.round() != widget.activeIndex) {
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      if (disableAnimations) {
        _pageController.jumpToPage(widget.activeIndex);
      } else {
        _pageController.animateToPage(
          widget.activeIndex,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  void _stepSlide(int delta) {
    final next = (widget.activeIndex + delta).clamp(
      0,
      widget.banners.length - 1,
    );
    if (next == widget.activeIndex) return;
    widget.onPageChanged(next);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) return const SizedBox.shrink();

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final isLargeText = textScale >= 1.5;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bannerHeight = 148.0 * textScale.clamp(1.0, 2.2);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: bannerHeight,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.banners.length,
            onPageChanged: widget.onPageChanged,
            itemBuilder: (context, index) {
              final banner = widget.banners[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: _PromoSlideCard(
                  banner: banner,
                  isLargeText: isLargeText,
                  onTap: () => widget.onBannerTap(banner),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HakandoTapScale(
              pressedScale: 0.9,
              semanticLabel: 'Promo sebelumnya',
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              onTap: widget.activeIndex > 0 ? () => _stepSlide(-1) : null,
              child: SizedBox(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                child: Center(
                  child: Icon(
                    Icons.chevron_left_rounded,
                    size: 20,
                    color: widget.activeIndex > 0
                        ? AppColors.primaryCta
                        : AppColors.inputBorder,
                  ),
                ),
              ),
            ),
            ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(widget.banners.length, (index) {
                  final isSelected = index == widget.activeIndex;
                  return AnimatedContainer(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isSelected ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryCta
                          : AppColors.warmBorder,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                    ),
                  );
                }),
              ),
            ),
            HakandoTapScale(
              pressedScale: 0.9,
              semanticLabel: 'Promo berikutnya',
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              onTap: widget.activeIndex < widget.banners.length - 1
                  ? () => _stepSlide(1)
                  : null,
              child: SizedBox(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                child: Center(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: widget.activeIndex < widget.banners.length - 1
                        ? AppColors.primaryCta
                        : AppColors.inputBorder,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PromoSlideCard extends StatelessWidget {
  const _PromoSlideCard({
    required this.banner,
    required this.isLargeText,
    required this.onTap,
  });

  final PromoBannerItem banner;
  final bool isLargeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HakandoTapScale(
      pressedScale: 0.98,
      semanticLabel:
          '${banner.badgeText}. ${banner.title}. ${banner.subtitle}. ${banner.ctaLabel}',
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primaryCta,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          boxShadow: const [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondaryTint,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusFull,
                      ),
                    ),
                    child: Text(
                      banner.badgeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    banner.title,
                    maxLines: isLargeText ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(
                      color: AppColors.onCta,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    banner.subtitle,
                    maxLines: isLargeText ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.onCta,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusFull,
                      ),
                    ),
                    child: Text(
                      banner.ctaLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!isLargeText) ...[
              const SizedBox(width: 12),
              ExcludeSemantics(
                child: Container(
                  width: 74,
                  height: 74,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryCtaHover,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/ic_hero_paw.svg',
                      width: 38,
                      height: 38,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
