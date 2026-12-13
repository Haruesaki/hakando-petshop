import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_profile_view_model.dart';
import '../widgets/admin_bottom_nav.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A05 - Profil Admin Hakando.
class AdminProfileView extends StatefulWidget {
  const AdminProfileView({super.key, this.viewModel});

  final AdminProfileViewModel? viewModel;

  @override
  State<AdminProfileView> createState() => _AdminProfileViewState();
}

class _AdminProfileViewState extends State<AdminProfileView> {
  late final AdminProfileViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminProfileViewModel();
  }

  @override
  void dispose() {
    if (_ownsViewModel) _viewModel.dispose();
    super.dispose();
  }

  Future<void> _showEditProfileDialog() async {
    final nameCtrl = TextEditingController(text: _viewModel.profile.name);
    final phoneCtrl =
        TextEditingController(text: _viewModel.profile.phone ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        title: Text('Edit Profil Admin', style: AppTypography.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Admin'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Nomor Telepon'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Batal',
              style: AppTypography.label.copyWith(color: AppColors.mutedText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Simpan',
              style: AppTypography.label.copyWith(
                color: AppColors.primaryCta,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (saved == true) {
      _viewModel.updateLocalProfile(
        name: nameCtrl.text,
        phone: phoneCtrl.text,
      );
      if (mounted) {
        showAdminSnackBar(context, 'Profil admin berhasil diperbarui.');
      }
    }

    nameCtrl.dispose();
    phoneCtrl.dispose();
  }

  void _showActivityHistorySheet() {
    final logs = _viewModel.activities;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Riwayat Aktivitas Admin', style: AppTypography.title),
              const SizedBox(height: 14),
              for (int i = 0; i < logs.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(logs[i].summary, style: AppTypography.bodyMd),
                      ),
                      Text(
                        logs[i].timeLabel,
                        style: AppTypography.captionSmall.copyWith(
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < logs.length - 1)
                  const Divider(height: 1, color: AppColors.divider),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    await _viewModel.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final profile = _viewModel.profile;
          final unreadNotif = _viewModel.unreadNotificationCount;

          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.screenTop,
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Profil', style: AppTypography.h1),
                        AdminHeaderIconButton(
                          icon: Icons.notifications_none_rounded,
                          tooltip: 'Notifikasi Toko',
                          badgeCount: unreadNotif,
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.adminNotifications),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Kartu Profil Admin Tengah
                    AdminSurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 22,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.secondaryTint,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.warmBorder,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              profile.initials,
                              style: AppTypography.h2.copyWith(
                                fontSize: 24,
                                color: AppColors.primaryCta,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            profile.name,
                            style: AppTypography.title.copyWith(fontSize: 18),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${profile.email} • ${profile.phone ?? '0812-3456-7890'}',
                            textAlign: TextAlign.center,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.mutedText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              const AdminPillBadge(
                                label: 'Admin Toko',
                                backgroundColor: AppColors.secondaryTint,
                                foregroundColor: AppColors.primaryCta,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                              ),
                              AdminPillBadge(
                                label: _viewModel.isVerifiedOnline
                                    ? 'Terverifikasi Online'
                                    : 'Mode Offline',
                                backgroundColor: _viewModel.isVerifiedOnline
                                    ? AppColors.successTint
                                    : AdminPillBadge.neutralBg,
                                foregroundColor: _viewModel.isVerifiedOnline
                                    ? AppColors.successDark
                                    : AppColors.mutedText,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Kartu Menu Pengaturan Admin
                    AdminSurfaceCard(
                      padding: EdgeInsets.zero,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                        child: Column(
                          children: [
                            _AdminProfileMenuRow(
                              title: 'Edit Profil & Foto',
                              onTap: _showEditProfileDialog,
                            ),
                            const Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: AppColors.divider,
                            ),
                            _AdminProfileMenuRow(
                              title: 'Riwayat Aktivitas Admin',
                              onTap: _showActivityHistorySheet,
                            ),
                            const Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: AppColors.divider,
                            ),
                            _AdminProfileMenuRow(
                              title: 'Notifikasi Toko ($unreadNotif)',
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.adminNotifications),
                            ),
                            const Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: AppColors.divider,
                            ),
                            _AdminProfileMenuRow(
                              title: 'Keamanan & Kata Sandi',
                              onTap: () => showAdminSnackBar(
                                context,
                                'Pengaturan Keamanan & Kata Sandi segera hadir.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Tombol Keluar Akun terpisah berlatar merah muda
                    HakandoTapScale(
                      pressedScale: 0.98,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      onTap: _handleLogout,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.dangerTint,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusLg),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.logout_rounded,
                              size: 20,
                              color: AppColors.dangerDark,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _viewModel.isLoggingOut
                                  ? 'Keluar...'
                                  : 'Keluar Akun',
                              style: AppTypography.bodySemiBold.copyWith(
                                color: AppColors.dangerDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: const AdminBottomNav(currentIndex: 4),
          );
        },
      ),
    );
  }
}

class _AdminProfileMenuRow extends StatelessWidget {
  const _AdminProfileMenuRow({
    required this.title,
    required this.onTap,
  });

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.secondaryTint,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.primaryCta,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.bodySemiBold.copyWith(fontSize: 15),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 21,
                color: AppColors.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}