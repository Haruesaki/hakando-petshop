import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../view_models/login_view_model.dart';
import '../widgets/login_decor_background.dart';
import '../widgets/login_form_card.dart';
import '../widgets/login_header.dart';
import '../widgets/petshop_trust_pill.dart';

/// Layar 02 - Masuk untuk aplikasi petshop Hakando.
class LoginView extends StatefulWidget {
  const LoginView({
    super.key,
    this.viewModel,
    this.initialNotice,
  });

  /// Opsional untuk injeksi pada pengujian widget.
  final LoginViewModel? viewModel;

  /// Pesan pengingat sesi (mis. sesi 12 jam habis / token ditolak server).
  final String? initialNotice;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  late final LoginViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? LoginViewModel();

    final notice = widget.initialNotice;
    if (notice != null && notice.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showFeedback(notice);
      });
    }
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
    FocusScope.of(context).unfocus();
    final isSuccess = await _viewModel.submitLogin();
    if (!mounted) return;

    if (isSuccess) {
      if (_viewModel.isAdminLogin) {
        Navigator.of(context).pushReplacementNamed(AppRoutes.adminHome);
      } else {
        Navigator.of(context).pushReplacementNamed(
          AppRoutes.profile,
          arguments: ProfileRouteArguments(
            userEmail: _viewModel.emailController.text.trim(),
            isOffline: false,
            isVerifiedOnline: true,
          ),
        );
      }
    } else if (_viewModel.submitError != null) {
      _showFeedback(_viewModel.submitError!);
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
            const LoginDecorBackground(),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.screenTop,
                      AppSpacing.screenHorizontal,
                      AppSpacing.lg,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(
                          0.0,
                          constraints.maxHeight -
                              AppSpacing.screenTop -
                              AppSpacing.lg,
                        ),
                      ),
                      child: ListenableBuilder(
                        listenable: _viewModel,
                        builder: (context, _) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const LoginHeader(),
                              const SizedBox(height: AppSpacing.sectionGap),
                              LoginFormCard(
                                viewModel: _viewModel,
                                onSubmit: _handleSubmit,
                                onForgotPassword: () => _showFeedback(
                                  'Fitur Lupa Kata Sandi segera hadir.',
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sectionGap),
                              const PetshopTrustPill(),
                              const SizedBox(height: AppSpacing.lg),
                              _RegisterFooter(
                                onRegisterTap: () => Navigator.of(context)
                                    .pushNamed(AppRoutes.register),
                              ),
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

class _RegisterFooter extends StatelessWidget {
  const _RegisterFooter({required this.onRegisterTap});

  final VoidCallback onRegisterTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 2,
        children: [
          Text(
            'Belum punya akun?',
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.mutedText,
            ),
          ),
          TextButton(
            onPressed: onRegisterTap,
            style: TextButton.styleFrom(
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              foregroundColor: AppColors.primaryCta,
            ),
            child: Text(
              'Daftar Sekarang',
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