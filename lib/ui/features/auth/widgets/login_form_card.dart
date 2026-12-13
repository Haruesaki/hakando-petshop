import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../../../core/widgets/hakando_text_field.dart';
import '../view_models/login_view_model.dart';

/// Kartu putih form masuk: Email/HP, Kata Sandi, Ingat saya, Lupa kata sandi,
/// dan tombol CTA Masuk.
class LoginFormCard extends StatelessWidget {
  const LoginFormCard({
    super.key,
    required this.viewModel,
    required this.onSubmit,
    required this.onForgotPassword,
  });

  final LoginViewModel viewModel;
  final VoidCallback onSubmit;
  final VoidCallback onForgotPassword;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.cardPaddingHorizontal,
        vertical: AppSpacing.cardPaddingVertical,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.warmBorder, width: 1),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HakandoTextField(
              label: 'Email atau Nomor HP',
              hintText: 'contoh@email.com',
              controller: viewModel.emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              errorText: viewModel.emailError,
              onChanged: viewModel.onEmailChanged,
              prefixIcon: SvgPicture.asset(
                'assets/icons/ic_mail.svg',
                width: 18,
                height: 18,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(height: AppSpacing.formFieldGap),
            HakandoTextField(
              label: 'Kata Sandi',
              hintText: 'Masukkan kata sandi',
              controller: viewModel.passwordController,
              obscureText: viewModel.obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              errorText: viewModel.passwordError,
              onChanged: viewModel.onPasswordChanged,
              onSubmitted: (_) => onSubmit(),
              prefixIcon: SvgPicture.asset(
                'assets/icons/ic_lock.svg',
                width: 18,
                height: 18,
                excludeFromSemantics: true,
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  viewModel.togglePasswordVisibility();
                },
                tooltip: viewModel.obscurePassword
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                icon: viewModel.obscurePassword
                    ? SvgPicture.asset(
                        'assets/icons/ic_eye.svg',
                        width: 18,
                        height: 18,
                        excludeFromSemantics: true,
                      )
                    : const Icon(
                        Icons.visibility_off_outlined,
                        size: 18,
                        color: AppColors.mutedText,
                      ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  _RememberMeCheckbox(
                    value: viewModel.rememberMe,
                    onChanged: () {
                      HapticFeedback.selectionClick();
                      viewModel.toggleRememberMe();
                    },
                  ),
                  TextButton(
                    onPressed: onForgotPassword,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(
                        AppSpacing.minTouchTarget,
                        AppSpacing.minTouchTarget,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      foregroundColor: AppColors.primaryCta,
                    ),
                    child: Text(
                      'Lupa kata sandi?',
                      style: AppTypography.label.copyWith(
                        color: AppColors.primaryCta,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            HakandoPrimaryButton(
              label: 'Masuk',
              isLoading: viewModel.isSubmitting,
              onPressed: onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}

class _RememberMeCheckbox extends StatelessWidget {
  const _RememberMeCheckbox({
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      label: 'Ingat saya',
      child: InkWell(
        onTap: onChanged,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: value ? AppColors.primaryCta : AppColors.canvas,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
                      border: Border.all(
                        color:
                            value ? AppColors.primaryCta : AppColors.inputBorder,
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: value
                        ? SvgPicture.asset(
                            'assets/icons/ic_check.svg',
                            width: 12,
                            height: 12,
                            excludeFromSemantics: true,
                          )
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Ingat saya',
                    style: AppTypography.label.copyWith(
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
