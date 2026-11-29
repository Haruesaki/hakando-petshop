import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../view_models/profile_view_model.dart';
import '../widgets/hakando_bottom_nav.dart';
import '../widgets/profile_decor_background.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_menu_card.dart';
import '../widgets/profile_orders_card.dart';
import '../widgets/profile_pets_section.dart';
import '../widgets/profile_user_card.dart';

/// Layar 03 - Profil untuk aplikasi petshop Hakando.
class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    this.userEmail,
    this.viewModel,
  });

  final String? userEmail;
  final ProfileViewModel? viewModel;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  late final ProfileViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        ProfileViewModel(initialEmail: widget.userEmail);
    _viewModel.loadProfile();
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

  Future<void> _showAddPetDialog() async {
    final nameController = TextEditingController();
    final breedController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          title: Text('Tambah Hewan Peliharaan', style: AppTypography.title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Hewan',
                  hintText: 'Contoh: Coco',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: breedController,
                decoration: const InputDecoration(
                  labelText: 'Jenis / Ras',
                  hintText: 'Contoh: Kucing Anggora',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Batal',
                style: AppTypography.label.copyWith(
                  color: AppColors.mutedText,
                ),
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
        );
      },
    );

    if (result == true) {
      final name = nameController.text.trim();
      final breed = breedController.text.trim();
      if (name.isNotEmpty && breed.isNotEmpty) {
        _viewModel.addPet(name: name, breed: breed);
        if (mounted) {
          _showFeedback('$name berhasil ditambahkan.');
        }
      }
    }

    nameController.dispose();
    breedController.dispose();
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
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final profile = _viewModel.profile;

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
                              color: AppColors.primaryCta,
                              backgroundColor: AppColors.secondaryTint,
                            ),
                          ),
                        if (_viewModel.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              _viewModel.errorMessage!,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                        ProfileHeader(
                          hasUnreadNotification: profile.hasUnreadNotification,
                          onNotificationTap: () {
                            _viewModel.markNotificationsRead();
                            _showFeedback('Halaman Notifikasi segera hadir.');
                          },
                          onCartTap: () => _showFeedback(
                            'Halaman Keranjang segera hadir.',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sectionGap),
                        ProfileUserCard(
                          profile: profile,
                          onEditTap: () => _showFeedback(
                            'Fitur Edit Profil segera hadir.',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sectionGap),
                        ProfilePetsSection(
                          pets: profile.pets,
                          onAddTap: _showAddPetDialog,
                          onPetTap: (pet) => _showFeedback(
                            '${pet.name} • ${pet.breed}',
                          ),
                        ),
                        const SizedBox(height: 18),
                        ProfileOrdersCard(
                          onViewAllTap: () => _showFeedback(
                            'Halaman Semua Pesanan segera hadir.',
                          ),
                          onStatusTap: (status) => _showFeedback(
                            'Menampilkan pesanan: $status.',
                          ),
                        ),
                        const SizedBox(height: 18),
                        ProfileMenuCard(
                          items: [
                            ProfileMenuItemData(
                              title: 'Edit Profil',
                              icon: Icons.edit_outlined,
                              onTap: () => _showFeedback(
                                'Fitur Edit Profil segera hadir.',
                              ),
                            ),
                            ProfileMenuItemData(
                              title: 'Alamat Pengiriman',
                              icon: Icons.location_on_outlined,
                              onTap: () => _showFeedback(
                                'Halaman Alamat Pengiriman segera hadir.',
                              ),
                            ),
                            ProfileMenuItemData(
                              title: 'Metode Pembayaran',
                              icon: Icons.credit_card_outlined,
                              onTap: () => _showFeedback(
                                'Halaman Metode Pembayaran segera hadir.',
                              ),
                            ),
                            ProfileMenuItemData(
                              title: 'Favorit Saya',
                              icon: Icons.favorite_border_rounded,
                              onTap: () => _showFeedback(
                                'Halaman Favorit Saya segera hadir.',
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
            onTap: (index) {
              _viewModel.selectNavTab(index);
              if (index != 3) {
                const labels = ['Beranda', 'Mall', 'Pesanan', 'Profil'];
                _showFeedback('Halaman ${labels[index]} segera hadir.');
              }
            },
          ),
        );
      },
    );
  }
}