import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_profile_view_model.dart';
import '../widgets/admin_bottom_nav.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A05 - Profil Admin Hakando.
class AdminProfileView extends StatefulWidget {
  const AdminProfileView({
    super.key,
    this.viewModel,
    this.imagePicker,
  });

  final AdminProfileViewModel? viewModel;
  final ImagePicker? imagePicker;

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _viewModel.refreshActivities(force: false);
    });
  }

  @override
  void dispose() {
    if (_ownsViewModel) _viewModel.dispose();
    super.dispose();
  }

  Widget _buildAvatarVisual({
    required double size,
    String? avatarUrl,
    required String initials,
    double fontSize = 24,
  }) {
    return _AdminAvatarCircle(
      size: size,
      avatarUrl: avatarUrl,
      initials: initials,
      fontSize: fontSize,
    );
  }

  Future<void> _showEditProfileDialog() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EditAdminProfileDialog(
        viewModel: _viewModel,
        imagePicker: widget.imagePicker,
      ),
    );

    if (saved == true && mounted) {
      showAdminSnackBar(context, 'Profil admin berhasil diperbarui.');
    }
  }

  void _showActivityHistorySheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            final logs = _viewModel.activities;
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Riwayat Aktivitas Admin', style: AppTypography.title),
                  const SizedBox(height: 14),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Belum ada aktivitas tercatat.',
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.mutedText,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: logs.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.divider),
                        itemBuilder: (context, index) {
                          final item = logs[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.summary,
                                    style: AppTypography.bodyMd,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  item.timeLabel,
                                  style: AppTypography.captionSmall.copyWith(
                                    color: AppColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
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
              child: RefreshIndicator(
                color: AppColors.primaryCta,
                onRefresh: _viewModel.refreshData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.screenTop,
                    AppSpacing.screenHorizontal,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_viewModel.isSyncing || _viewModel.isSavingProfile)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: LinearProgressIndicator(
                            minHeight: 2.5,
                            semanticsLabel: 'Memuat profil admin',
                            color: AppColors.primaryCta,
                            backgroundColor: AppColors.secondaryTint,
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Profil',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.h1,
                            ),
                          ),
                          const SizedBox(width: 8),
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
                            _buildAvatarVisual(
                              size: 76,
                              avatarUrl: profile.avatarUrl,
                              initials: profile.initials,
                              fontSize: 24,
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

class _AdminAvatarCircle extends StatelessWidget {
  const _AdminAvatarCircle({
    required this.size,
    required this.initials,
    this.memoryBytes,
    this.avatarUrl,
    this.fontSize = 24,
  });

  final double size;
  final Uint8List? memoryBytes;
  final String? avatarUrl;
  final String initials;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = avatarUrl?.trim();
    final hasMemory = memoryBytes != null && memoryBytes!.isNotEmpty;
    final hasUrl = trimmedUrl != null && trimmedUrl.isNotEmpty;

    Widget content;
    if (hasMemory) {
      content = ClipOval(
        child: Image.memory(
          memoryBytes!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Center(
            child: Text(
              initials,
              style: AppTypography.h2.copyWith(
                fontSize: fontSize,
                color: AppColors.primaryCta,
              ),
            ),
          ),
        ),
      );
    } else if (hasUrl) {
      content = HakandoNetworkImage(
        imageUrl: trimmedUrl,
        fallbackAsset: 'assets/icons/ic_user.svg',
        width: size,
        height: size,
        fit: BoxFit.cover,
        borderRadius: BorderRadius.circular(size / 2),
        fallbackPadding: EdgeInsets.all(size * 0.24),
        fallbackColorFilter: const ColorFilter.mode(
          AppColors.primaryCta,
          BlendMode.srcIn,
        ),
      );
    } else {
      content = Center(
        child: Text(
          initials,
          style: AppTypography.h2.copyWith(
            fontSize: fontSize,
            color: AppColors.primaryCta,
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.secondaryTint,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.warmBorder,
          width: 1.5,
        ),
      ),
      child: content,
    );
  }
}

class _EditAdminProfileDialog extends StatefulWidget {
  const _EditAdminProfileDialog({
    required this.viewModel,
    this.imagePicker,
  });

  final AdminProfileViewModel viewModel;
  final ImagePicker? imagePicker;

  @override
  State<_EditAdminProfileDialog> createState() =>
      _EditAdminProfileDialogState();
}

class _EditAdminProfileDialogState extends State<_EditAdminProfileDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _provinceCtrl;

  bool _isBusy = false;
  String? _dialogError;
  Uint8List? _previewBytes;

  @override
  void initState() {
    super.initState();
    final profile = widget.viewModel.profile;
    _nameCtrl = TextEditingController(text: profile.name);
    _phoneCtrl = TextEditingController(text: profile.phone ?? '');
    _addressCtrl = TextEditingController(text: profile.address ?? '');
    _cityCtrl = TextEditingController(text: profile.city ?? '');
    _provinceCtrl = TextEditingController(text: profile.province ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _provinceCtrl.dispose();
    super.dispose();
  }

  Future<void> _handlePickAndUploadAvatar() async {
    if (_isBusy) return;
    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _isBusy = true;
        _dialogError = null;
      });
      final fileName = picked.name.trim().isNotEmpty
          ? picked.name.trim()
          : 'admin_avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final err = await widget.viewModel.uploadAvatarBytes(
        bytes,
        filename: fileName,
        filePath: picked.path,
      );
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        if (err != null) {
          _dialogError = err;
        } else {
          _previewBytes = bytes;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _dialogError = 'Tidak dapat membuka galeri pada perangkat ini.';
        });
      }
    }
  }

  Future<void> _handleDeleteAvatar() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _dialogError = null;
    });
    final err = await widget.viewModel.deleteAdminAvatar();
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      if (err != null) {
        _dialogError = err;
      } else {
        _previewBytes = null;
      }
    });
  }

  Future<void> _handleSubmitProfile() async {
    if (_isBusy) return;
    final trimmedName = _nameCtrl.text.trim();
    if (trimmedName.isEmpty) {
      setState(() => _dialogError = 'Nama admin wajib diisi.');
      return;
    }
    setState(() {
      _isBusy = true;
      _dialogError = null;
    });
    final err = await widget.viewModel.updateAdminProfile(
      name: trimmedName,
      phone: _phoneCtrl.text,
      address: _addressCtrl.text,
      city: _cityCtrl.text,
      province: _provinceCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _isBusy = false;
        _dialogError = err;
      });
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUrl = widget.viewModel.profile.avatarUrl;
    final hasAvatar = (_previewBytes != null && _previewBytes!.isNotEmpty) ||
        (currentUrl != null && currentUrl.trim().isNotEmpty);

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      title: Text('Edit Profil & Foto', style: AppTypography.title),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _AdminAvatarCircle(
                    size: 58,
                    memoryBytes: _previewBytes,
                    avatarUrl: currentUrl,
                    initials: widget.viewModel.profile.initials,
                    fontSize: 19,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        TextButton.icon(
                          onPressed: _isBusy ? null : _handlePickAndUploadAvatar,
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 17,
                          ),
                          label: const Text('Pilih Foto'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryCta,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                          ),
                        ),
                        if (hasAvatar)
                          TextButton.icon(
                            onPressed: _isBusy ? null : _handleDeleteAvatar,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 17,
                            ),
                            label: const Text('Hapus Foto'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.dangerDark,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                enabled: !_isBusy,
                decoration: const InputDecoration(
                  labelText: 'Nama Admin *',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phoneCtrl,
                enabled: !_isBusy,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor Telepon',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _addressCtrl,
                enabled: !_isBusy,
                decoration: const InputDecoration(
                  labelText: 'Alamat Toko',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _cityCtrl,
                enabled: !_isBusy,
                decoration: const InputDecoration(
                  labelText: 'Kota',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _provinceCtrl,
                enabled: !_isBusy,
                decoration: const InputDecoration(
                  labelText: 'Provinsi',
                ),
              ),
              if (_dialogError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _dialogError!,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isBusy ? null : () => Navigator.of(context).pop(false),
          child: Text(
            'Batal',
            style: AppTypography.label.copyWith(
              color: AppColors.mutedText,
            ),
          ),
        ),
        TextButton(
          onPressed: _isBusy ? null : _handleSubmitProfile,
          child: _isBusy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryCta,
                  ),
                )
              : Text(
                  'Simpan',
                  style: AppTypography.label.copyWith(
                    color: AppColors.primaryCta,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ],
    );
  }
}