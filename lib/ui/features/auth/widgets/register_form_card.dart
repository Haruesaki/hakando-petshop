import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../../../core/widgets/hakando_text_field.dart';
import '../view_models/register_view_model.dart';
import 'auth_checkbox.dart';

/// Kartu putih form pendaftaran akun baru Hakando.
class RegisterFormCard extends StatelessWidget {
  const RegisterFormCard({
    super.key,
    required this.viewModel,
    required this.onSubmit,
  });

  final RegisterViewModel viewModel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.cardPaddingHorizontal,
        vertical: AppSpacing.md,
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
              label: 'Nama Lengkap',
              hintText: 'Contoh: Siti Rahma',
              controller: viewModel.fullNameController,
              focusNode: viewModel.fullNameFocusNode,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              errorText: viewModel.fullNameError,
              onChanged: viewModel.onFullNameChanged,
              onEditingComplete: viewModel.emailFocusNode.requestFocus,
              prefixIcon: const _FormAssetIcon('assets/icons/ic_user.svg'),
            ),
            const SizedBox(height: 12),
            HakandoTextField(
              label: 'Email',
              hintText: 'contoh@email.com',
              controller: viewModel.emailController,
              focusNode: viewModel.emailFocusNode,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              errorText: viewModel.emailError,
              onChanged: viewModel.onEmailChanged,
              onEditingComplete: viewModel.phoneFocusNode.requestFocus,
              prefixIcon: const _FormAssetIcon('assets/icons/ic_mail.svg'),
            ),
            const SizedBox(height: 12),
            HakandoTextField(
              label: 'Nomor HP',
              hintText: '0812xxxxxxxx',
              controller: viewModel.phoneController,
              focusNode: viewModel.phoneFocusNode,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.telephoneNumber],
              errorText: viewModel.phoneError,
              onChanged: viewModel.onPhoneChanged,
              onEditingComplete: viewModel.passwordFocusNode.requestFocus,
              prefixIcon: const _FormAssetIcon('assets/icons/ic_phone.svg'),
            ),
            const SizedBox(height: 12),
            HakandoTextField(
              label: 'Kata Sandi',
              hintText: 'Minimal 8 karakter',
              controller: viewModel.passwordController,
              focusNode: viewModel.passwordFocusNode,
              obscureText: viewModel.obscurePassword,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              errorText: viewModel.passwordError,
              onChanged: viewModel.onPasswordChanged,
              onEditingComplete: viewModel.confirmPasswordFocusNode.requestFocus,
              prefixIcon: const _FormAssetIcon('assets/icons/ic_lock.svg'),
              suffixIcon: _PasswordVisibilityToggle(
                isObscured: viewModel.obscurePassword,
                fieldLabel: 'kata sandi',
                onToggle: viewModel.togglePasswordVisibility,
              ),
            ),
            const SizedBox(height: 12),
            HakandoTextField(
              label: 'Konfirmasi Kata Sandi',
              hintText: 'Ulangi kata sandi',
              controller: viewModel.confirmPasswordController,
              focusNode: viewModel.confirmPasswordFocusNode,
              obscureText: viewModel.obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              errorText: viewModel.confirmPasswordError,
              onChanged: viewModel.onConfirmPasswordChanged,
              onSubmitted: (_) => onSubmit(),
              prefixIcon: const _FormAssetIcon('assets/icons/ic_lock.svg'),
              suffixIcon: _PasswordVisibilityToggle(
                isObscured: viewModel.obscureConfirmPassword,
                fieldLabel: 'konfirmasi kata sandi',
                onToggle: viewModel.toggleConfirmPasswordVisibility,
              ),
            ),
            const SizedBox(height: 6),
            AuthCheckbox(
              value: viewModel.acceptedTerms,
              focusNode: viewModel.termsFocusNode,
              label: 'Saya setuju dengan Syarat & Ketentuan Hakando',
              expandLabel: true,
              errorText: viewModel.termsError,
              onChanged: () {
                HapticFeedback.selectionClick();
                viewModel.toggleAcceptedTerms();
              },
            ),
            const SizedBox(height: 10),
            HakandoPrimaryButton(
              label: 'Daftar Sekarang',
              isLoading: viewModel.isSubmitting,
              onPressed: onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}

class _FormAssetIcon extends StatelessWidget {
  const _FormAssetIcon(this.assetPath);

  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      assetPath,
      width: 18,
      height: 18,
      excludeFromSemantics: true,
    );
  }
}

class _PasswordVisibilityToggle extends StatelessWidget {
  const _PasswordVisibilityToggle({
    required this.isObscured,
    required this.onToggle,
    required this.fieldLabel,
  });

  final bool isObscured;
  final VoidCallback onToggle;
  final String fieldLabel;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        onToggle();
      },
      tooltip:
          isObscured ? 'Tampilkan $fieldLabel' : 'Sembunyikan $fieldLabel',
      constraints: const BoxConstraints(
        minWidth: AppSpacing.minTouchTarget,
        minHeight: AppSpacing.minTouchTarget,
      ),
      icon: isObscured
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
    );
  }
}
