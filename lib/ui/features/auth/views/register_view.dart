import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../view_models/register_view_model.dart';
import '../widgets/register_decor_background.dart';
import '../widgets/register_form_card.dart';
import '../widgets/register_header.dart';

/// Layar 04 - Daftar untuk aplikasi petshop Hakando.
class RegisterView extends StatefulWidget {
  const RegisterView({
    super.key,
    this.viewModel,
  });

  /// Opsional untuk injeksi pada pengujian widget.
  final RegisterViewModel? viewModel;

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  late final RegisterViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? RegisterViewModel();
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: AppTypography.bodyMd.copyWith(color: AppColors.onCta),
          ),
          backgroundColor: AppColors.primaryDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
        ),
      );
  }

  Future<void> _handleSubmit() async {
    final isSuccess = await _viewModel.submitRegister();
    if (!mounted) return;

    if (isSuccess) {
      FocusScope.of(context).unfocus();
      final email = _viewModel.emailController.text.trim();
      const noticeSuffix = 'Silakan masuk dengan akun baru Anda.';
      final notice = email.isNotEmpty
          ? 'Akun $email berhasil dibuat. $noticeSuffix'
          : 'Pendaftaran berhasil. $noticeSuffix';

      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
        arguments: LoginRouteArguments(noticeMessage: notice),
      );
    } else {
      _viewModel.focusFirstError();
      if (_viewModel.submitError != null) {
        _showFeedback(_viewModel.submitError!);
      }
    }
  }

  void _navigateToLogin() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Stack(
          children: [
            const RegisterDecorBackground(),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.sm,
                      AppSpacing.screenHorizontal,
                      AppSpacing.lg,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(
                          0.0,
                          constraints.maxHeight -
                              AppSpacing.sm -
                              AppSpacing.lg,
                        ),
                      ),
                      child: ListenableBuilder(
                        listenable: _viewModel,
                        builder: (context, _) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RegisterHeader(onBackTap: _navigateToLogin),
                              const SizedBox(height: AppSpacing.md),
                              RegisterFormCard(
                                viewModel: _viewModel,
                                onSubmit: _handleSubmit,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              _LoginFooter(onLoginTap: _navigateToLogin),
                            ],
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginFooter extends StatelessWidget {
  const _LoginFooter({required this.onLoginTap});

  final VoidCallback onLoginTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 2,
        children: [
          Text(
            'Sudah punya akun?',
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.mutedText,
            ),
          ),
          TextButton(
            onPressed: onLoginTap,
            style: TextButton.styleFrom(
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              foregroundColor: AppColors.primaryCta,
            ),
            child: Text(
              'Masuk',
              style: AppTypography.buttonPrimary.copyWith(
                color: AppColors.primaryCta,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
