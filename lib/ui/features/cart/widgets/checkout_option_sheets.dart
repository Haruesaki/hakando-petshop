import 'package:flutter/material.dart';

import '../../../../domain/models/transaction_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';

/// Header bottom sheet dengan judul dan tombol tutup 48 × 48 dp aksesibel.
class HakandoSheetHeader extends StatelessWidget {
  const HakandoSheetHeader({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: AppTypography.h2),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          excludeFromSemantics: true,
          message: 'Tutup',
          child: HakandoTapScale(
            pressedScale: 0.9,
            semanticLabel: 'Tutup',
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            onTap: () => Navigator.of(context).pop(),
            child: const SizedBox(
              width: AppSpacing.minTouchTarget,
              height: AppSpacing.minTouchTarget,
              child: Center(
                child: Icon(
                  Icons.close_rounded,
                  size: 22,
                  color: AppColors.mutedText,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Sheet pilihan alamat pengiriman pada 12 - Checkout.
Future<ShippingAddress?> showAddressPickerSheet(
  BuildContext context, {
  required List<ShippingAddress> addresses,
  required ShippingAddress selected,
}) {
  return showModalBottomSheet<ShippingAddress>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusLg),
      ),
    ),
    builder: (context) {
      return _PickerSheetShell(
        title: 'Pilih Alamat Pengiriman',
        children: [
          for (final address in addresses)
            _SelectableOptionCard(
              title: address.recipientSummary,
              subtitle: address.fullAddress,
              badge: address.isPrimary ? 'Utama' : null,
              isSelected: address.id == selected.id,
              onTap: () => Navigator.of(context).pop(address),
            ),
        ],
      );
    },
  );
}

/// Sheet pilihan metode pengiriman pada 12 - Checkout.
Future<ShippingOption?> showShippingPickerSheet(
  BuildContext context, {
  required List<ShippingOption> options,
  required ShippingOption selected,
}) {
  return showModalBottomSheet<ShippingOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusLg),
      ),
    ),
    builder: (context) {
      return _PickerSheetShell(
        title: 'Pilih Pengiriman',
        children: [
          for (final option in options)
            _SelectableOptionCard(
              title: option.name,
              subtitle: option.etaLabel,
              trailingText: option.formattedCost,
              isSelected: option.id == selected.id,
              onTap: () => Navigator.of(context).pop(option),
            ),
        ],
      );
    },
  );
}

/// Sheet pilihan metode pembayaran pada 12 - Checkout.
Future<PaymentMethodOption?> showPaymentPickerSheet(
  BuildContext context, {
  required List<PaymentMethodOption> methods,
  required PaymentMethodOption selected,
}) {
  return showModalBottomSheet<PaymentMethodOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusLg),
      ),
    ),
    builder: (context) {
      return _PickerSheetShell(
        title: 'Metode Pembayaran',
        children: [
          for (final method in methods)
            _SelectableOptionCard(
              title: method.label,
              subtitle: method.subtitle,
              isSelected: method.id == selected.id,
              onTap: () => Navigator.of(context).pop(method),
            ),
        ],
      );
    },
  );
}

class _PickerSheetShell extends StatelessWidget {
  const _PickerSheetShell({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
            HakandoSheetHeader(title: title),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SelectableOptionCard extends StatelessWidget {
  const _SelectableOptionCard({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
    this.trailingText,
    this.badge,
  });

  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;
  final String? trailingText;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final semanticSummary = [
      title,
      ?badge,
      subtitle,
      ?trailingText,
    ].join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HakandoTapScale(
        pressedScale: 0.98,
        isSelected: isSelected,
        semanticLabel: semanticSummary,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.secondaryTint : AppColors.canvas,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: isSelected ? AppColors.primaryCta : AppColors.warmBorder,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(title, style: AppTypography.bodySemiBold),
                        if (badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusFull,
                              ),
                            ),
                            child: Text(
                              badge!,
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingText != null) ...[
                const SizedBox(width: 8),
                Text(
                  trailingText!,
                  style: AppTypography.label.copyWith(
                    color: AppColors.primaryCta,
                  ),
                ),
              ],
              const SizedBox(width: 8),
              if (isSelected)
                const ExcludeSemantics(
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primaryCta,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
