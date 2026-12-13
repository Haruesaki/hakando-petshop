import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../../domain/models/transaction_models.dart';
import '../../../../domain/models/user_profile.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_bottom_nav.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../../../core/widgets/hakando_tab_app_bar.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/profile_view_model.dart';
import '../widgets/profile_decor_background.dart';
import '../widgets/profile_menu_card.dart';
import '../widgets/profile_offline_banner.dart';
import '../widgets/profile_orders_card.dart';
import '../widgets/profile_pets_section.dart';
import '../widgets/profile_user_card.dart';

/// Layar 03 - Profil untuk aplikasi petshop Hakando.
class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    this.userEmail,
    this.initialProfile,
    this.initialOffline = false,
    this.initialVerifiedOnline = false,
    this.initialStatusMessage,
    this.viewModel,
  });

  final String? userEmail;
  final UserProfile? initialProfile;
  final bool initialOffline;
  final bool initialVerifiedOnline;
  final String? initialStatusMessage;
  final ProfileViewModel? viewModel;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> with WidgetsBindingObserver {
  late final ProfileViewModel _viewModel;
  late final bool _ownsViewModel;
  bool _hasTriggeredRedirect = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        ProfileViewModel(
          initialEmail: widget.userEmail,
          initialProfile: widget.initialProfile,
          initialOffline: widget.initialOffline,
          initialVerifiedOnline: widget.initialVerifiedOnline,
          initialStatusMessage: widget.initialStatusMessage,
        );

    _viewModel.addListener(_handleViewModelEvents);
    _viewModel.startMonitoring();

    if (widget.initialProfile == null && !widget.initialOffline) {
      _viewModel.loadProfile();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _viewModel.onAppResumed();
    }
  }

  void _handleViewModelEvents() {
    if (!mounted) return;

    if (_viewModel.shouldRedirectToLogin && !_hasTriggeredRedirect) {
      _hasTriggeredRedirect = true;
      final notice = _viewModel.sessionRedirectMessage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.login,
          (route) => false,
          arguments: LoginRouteArguments(noticeMessage: notice),
        );
      });
      return;
    }

    if (_viewModel.justVerifiedOnline) {
      _viewModel.consumeVerifiedOnlineNotice();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        HapticFeedback.lightImpact();
        _showFeedback('Koneksi kembali normal. Akun Anda telah terverifikasi.');
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.removeListener(_handleViewModelEvents);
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

  void _runIfOnlineVerified(VoidCallback action) {
    if (_viewModel.hasFullAccess) {
      action();
      return;
    }
    _showFeedback(
      'Akses penuh terkunci saat offline. Hubungkan internet untuk verifikasi otomatis.',
    );
  }

  Future<void> _showAddPetDialog() async {
    final nameController = TextEditingController();
    final breedController = TextEditingController();
    String? validationError;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
              title: Text('Tambah Hewan Peliharaan', style: AppTypography.title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameController,
                    onChanged: (_) {
                      if (validationError != null) {
                        setDialogState(() => validationError = null);
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Nama Hewan',
                      hintText: 'Contoh: Coco',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: breedController,
                    onChanged: (_) {
                      if (validationError != null) {
                        setDialogState(() => validationError = null);
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Jenis / Ras',
                      hintText: 'Contoh: Kucing Anggora',
                    ),
                  ),
                  if (validationError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      container: true,
                      liveRegion: true,
                      child: Text(
                        validationError!,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(
                    'Batal',
                    style: AppTypography.label.copyWith(
                      color: AppColors.mutedText,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    final breed = breedController.text.trim();
                    if (name.isEmpty || breed.isEmpty) {
                      setDialogState(() {
                        validationError =
                            'Nama hewan dan jenis/ras wajib diisi.';
                      });
                      return;
                    }
                    Navigator.of(dialogContext).pop(true);
                  },
                  child: Text(
                    'Simpan',
                    style: AppTypography.label.copyWith(
                      color: AppColors.primaryCta,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      final name = nameController.text.trim();
      final breed = breedController.text.trim();
      if (name.isNotEmpty && breed.isNotEmpty) {
        _viewModel.addPet(name: name, breed: breed);
        if (mounted) {
          HapticFeedback.lightImpact();
          _showFeedback('$name berhasil ditambahkan.');
        }
      }
    }

    nameController.dispose();
    breedController.dispose();
  }

  Future<void> _showEditProfileSheet() async {
    final resultMessage = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (_) => _EditProfileSheet(viewModel: _viewModel),
    );

    if (!mounted || resultMessage == null || resultMessage.isEmpty) return;
    HapticFeedback.lightImpact();
    _showFeedback(resultMessage);
  }

  Future<void> _handleLogout() async {
    HapticFeedback.mediumImpact();
    await _viewModel.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final profile = _viewModel.profile;
        final isLocked = !_viewModel.hasFullAccess;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: Stack(
            children: [
              const ProfileDecorBackground(),
              SafeArea(
                child: RefreshIndicator(
                  color: AppColors.primaryCta,
                  onRefresh: _viewModel.loadProfile,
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
                        if (_viewModel.isLoading)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: LinearProgressIndicator(
                              minHeight: 2.5,
                              semanticsLabel: 'Memuat data profil',
                              color: AppColors.primaryCta,
                              backgroundColor: AppColors.secondaryTint,
                            ),
                          ),
                        HakandoTabAppBar(
                          title: 'Profil',
                          hasUnreadChat: profile.hasUnreadNotification,
                          cartCount: _viewModel.cartCount,
                          isLocked: isLocked,
                          onChatTap: () => _runIfOnlineVerified(() {
                            _viewModel.markNotificationsRead();
                            Navigator.of(context).pushNamed(AppRoutes.chats);
                          }),
                          onCartTap: () => _runIfOnlineVerified(
                            () => Navigator.of(context).pushNamed(
                              AppRoutes.cart,
                            ),
                          ),
                        ),
                        AnimatedSize(
                          duration: disableAnimations
                              ? Duration.zero
                              : const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          child: _viewModel.isOffline
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 14),
                                  child: ProfileOfflineBanner(
                                    isVerifying: _viewModel.isVerifyingSession,
                                    onRetryTap:
                                        _viewModel.verifyAndRefreshSession,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        const SizedBox(height: AppSpacing.sectionGap),
                        ProfileUserCard(
                          profile: profile,
                          isOffline: _viewModel.isOffline,
                          isVerifiedOnline: _viewModel.isVerifiedOnline,
                          onEditTap: () =>
                              _runIfOnlineVerified(_showEditProfileSheet),
                        ),
                        const SizedBox(height: AppSpacing.sectionGap),
                        ProfilePetsSection(
                          pets: profile.pets,
                          isLocked: isLocked,
                          onAddTap: () =>
                              _runIfOnlineVerified(_showAddPetDialog),
                          onPetTap: (pet) => _showFeedback(
                            '${pet.name} • ${pet.breed}',
                          ),
                        ),
                        const SizedBox(height: 18),
                        ProfileOrdersCard(
                          isLocked: isLocked,
                          onViewAllTap: () => _runIfOnlineVerified(
                            () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.orders),
                          ),
                          onStatusTap: (status) => _runIfOnlineVerified(() {
                            final mapped = switch (status) {
                              'Belum Bayar' => OrderStatus.belumBayar,
                              'Dikemas' => OrderStatus.dikemas,
                              'Dikirim' => OrderStatus.dikirim,
                              'Selesai' => OrderStatus.selesai,
                              _ => null,
                            };
                            Navigator.of(context).pushReplacementNamed(
                              AppRoutes.orders,
                              arguments: OrdersRouteArguments(
                                initialFilter: mapped,
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 18),
                        ProfileMenuCard(
                          items: [
                            ProfileMenuItemData(
                              title: 'Edit Profil',
                              icon: Icons.edit_outlined,
                              isLocked: isLocked,
                              onTap: () =>
                                  _runIfOnlineVerified(_showEditProfileSheet),
                            ),
                            ProfileMenuItemData(
                              title: 'Alamat Pengiriman',
                              icon: Icons.location_on_outlined,
                              isLocked: isLocked,
                              onTap: () => _runIfOnlineVerified(
                                () => _showFeedback(
                                  'Halaman Alamat Pengiriman segera hadir.',
                                ),
                              ),
                            ),
                            ProfileMenuItemData(
                              title: 'Metode Pembayaran',
                              icon: Icons.credit_card_outlined,
                              isLocked: isLocked,
                              onTap: () => _runIfOnlineVerified(
                                () => _showFeedback(
                                  'Halaman Metode Pembayaran segera hadir.',
                                ),
                              ),
                            ),
                            ProfileMenuItemData(
                              title: 'Favorit Saya',
                              icon: Icons.favorite_border_rounded,
                              isLocked: isLocked,
                              onTap: () => _runIfOnlineVerified(
                                () => _showFeedback(
                                  'Halaman Favorit Saya segera hadir.',
                                ),
                              ),
                            ),
                            ProfileMenuItemData(
                              title: 'Pusat Bantuan',
                              icon: Icons.help_outline_rounded,
                              onTap: () => _showFeedback(
                                'Halaman Pusat Bantuan segera hadir.',
                              ),
                            ),
                            ProfileMenuItemData(
                              title: _viewModel.isLoggingOut
                                  ? 'Keluar...'
                                  : 'Keluar Akun',
                              icon: Icons.logout_rounded,
                              isDanger: true,
                              onTap: _handleLogout,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: HakandoBottomNav(
            currentIndex: _viewModel.selectedNavIndex,
            lockedIndices: isLocked ? const {0, 1, 2} : const {},
            onTap: (index) {
              if (index == 3) {
                _viewModel.selectNavTab(index);
                return;
              }
              _runIfOnlineVerified(() {
                _viewModel.selectNavTab(index);
                if (index == 0) {
                  Navigator.of(context).pushReplacementNamed(AppRoutes.home);
                  return;
                }
                if (index == 1) {
                  Navigator.of(context).pushReplacementNamed(AppRoutes.mall);
                  return;
                }
                Navigator.of(context).pushReplacementNamed(AppRoutes.orders);
              });
            },
          ),
        );
      },
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.viewModel});

  final ProfileViewModel viewModel;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _provinceController;

  String? _inlineError;
  String? _inlineSuccess;

  @override
  void initState() {
    super.initState();
    final profile = widget.viewModel.profile;
    _fullNameController = TextEditingController(text: profile.name);
    _phoneController = TextEditingController(text: profile.phone ?? '');
    _addressController = TextEditingController(text: profile.address ?? '');
    _cityController = TextEditingController(text: profile.city ?? '');
    _provinceController = TextEditingController(text: profile.province ?? '');
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _provinceController.dispose();
    super.dispose();
  }

  void _clearMessages() {
    if (_inlineError != null || _inlineSuccess != null) {
      setState(() {
        _inlineError = null;
        _inlineSuccess = null;
      });
    }
  }

  Future<void> _handlePickAvatar() async {
    _clearMessages();
    try {
      final picked = await widget.viewModel.pickAvatarFile();
      if (!mounted || picked == null) return;

      final error = await widget.viewModel.uploadAvatarBytes(
        bytes: picked.bytes,
        filename: picked.filename,
      );
      if (!mounted) return;

      setState(() {
        if (error != null) {
          _inlineError = error;
          _inlineSuccess = null;
        } else {
          _inlineError = null;
          _inlineSuccess = 'Foto profil berhasil diperbarui.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _inlineError = 'Gagal memilih foto: $e';
        _inlineSuccess = null;
      });
    }
  }

  Future<void> _handleDeleteAvatar() async {
    _clearMessages();
    final error = await widget.viewModel.deleteUserAvatar();
    if (!mounted) return;

    setState(() {
      if (error != null) {
        _inlineError = error;
        _inlineSuccess = null;
      } else {
        _inlineError = null;
        _inlineSuccess = 'Foto profil berhasil dihapus.';
      }
    });
  }

  Future<void> _handleSave() async {
    final fullName = _fullNameController.text.trim();
    if (fullName.isEmpty) {
      setState(() {
        _inlineError = 'Nama lengkap wajib diisi.';
        _inlineSuccess = null;
      });
      return;
    }

    _clearMessages();
    final error = await widget.viewModel.updateUserProfile(
      fullName: fullName,
      phone: _phoneController.text,
      address: _addressController.text,
      city: _cityController.text,
      province: _provinceController.text,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _inlineError = error;
        _inlineSuccess = null;
      });
      return;
    }

    Navigator.of(context).pop('Profil berhasil diperbarui.');
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      borderSide: const BorderSide(color: AppColors.inputBorder),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: AppTypography.label.copyWith(color: AppColors.mutedText),
      hintStyle: AppTypography.bodyMd.copyWith(color: AppColors.mutedText),
      filled: true,
      fillColor: AppColors.canvas,
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        borderSide: const BorderSide(color: AppColors.primaryCta, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final profile = widget.viewModel.profile;
        final isSaving = widget.viewModel.isSavingProfile;
        final hasAvatar =
            profile.avatarUrl != null && profile.avatarUrl!.trim().isNotEmpty;

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: viewInsets.bottom),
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
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Edit Profil & Foto',
                            style: AppTypography.h2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Tooltip(
                        excludeFromSemantics: true,
                        message: 'Tutup',
                        child: HakandoTapScale(
                          pressedScale: 0.9,
                          semanticLabel: 'Tutup',
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusFull),
                          onTap: isSaving
                              ? null
                              : () => Navigator.of(context).pop(),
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
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(color: AppColors.warmBorder),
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
                            border: Border.all(
                              color: AppColors.warmBorder,
                              width: 1.5,
                            ),
                          ),
                          child: hasAvatar
                              ? Image.network(
                                  profile.avatarUrl!,
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  semanticLabel: 'Foto profil ${profile.name}',
                                  errorBuilder: (_, _, _) => Text(
                                    profile.initials,
                                    style: AppTypography.h2.copyWith(
                                      color: AppColors.primaryCta,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                )
                              : ExcludeSemantics(
                                  child: Text(
                                    profile.initials,
                                    style: AppTypography.h2.copyWith(
                                      color: AppColors.primaryCta,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: isSaving ? null : _handlePickAvatar,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(
                                    AppSpacing.minTouchTarget,
                                    AppSpacing.minTouchTarget,
                                  ),
                                  side: const BorderSide(
                                    color: AppColors.primaryCta,
                                  ),
                                  foregroundColor: AppColors.primaryCta,
                                  backgroundColor: AppColors.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusSm,
                                    ),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  'Pilih Foto',
                                  style: AppTypography.label.copyWith(
                                    color: isSaving
                                        ? AppColors.mutedText
                                        : AppColors.primaryCta,
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: (!hasAvatar || isSaving)
                                    ? null
                                    : _handleDeleteAvatar,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(
                                    AppSpacing.minTouchTarget,
                                    AppSpacing.minTouchTarget,
                                  ),
                                  side: BorderSide(
                                    color: (!hasAvatar || isSaving)
                                        ? AppColors.inputBorder
                                        : AppColors.dangerDark,
                                  ),
                                  foregroundColor: AppColors.dangerDark,
                                  backgroundColor: AppColors.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusSm,
                                    ),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  'Hapus Foto',
                                  style: AppTypography.label.copyWith(
                                    color: (!hasAvatar || isSaving)
                                        ? AppColors.mutedText
                                        : AppColors.dangerDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _fullNameController,
                    enabled: !isSaving,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _clearMessages(),
                    decoration: _fieldDecoration(
                      label: 'Nama Lengkap',
                      hint: 'Masukkan nama lengkap',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _phoneController,
                    enabled: !isSaving,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _clearMessages(),
                    decoration: _fieldDecoration(
                      label: 'Nomor Telepon',
                      hint: 'Contoh: 081234567890',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _addressController,
                    enabled: !isSaving,
                    maxLines: 2,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _clearMessages(),
                    decoration: _fieldDecoration(
                      label: 'Alamat',
                      hint: 'Masukkan alamat lengkap',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _cityController,
                    enabled: !isSaving,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _clearMessages(),
                    decoration: _fieldDecoration(
                      label: 'Kota',
                      hint: 'Contoh: Bandar Lampung',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _provinceController,
                    enabled: !isSaving,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => _clearMessages(),
                    decoration: _fieldDecoration(
                      label: 'Provinsi',
                      hint: 'Contoh: Lampung',
                    ),
                  ),
                  if (_inlineError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      container: true,
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerTint,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                        ),
                        child: Text(
                          _inlineError!,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.dangerDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (_inlineSuccess != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      container: true,
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.successTint,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                        ),
                        child: Text(
                          _inlineSuccess!,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.successDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  HakandoPrimaryButton(
                    label: 'Simpan',
                    isLoading: isSaving,
                    onPressed: isSaving ? null : _handleSave,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
