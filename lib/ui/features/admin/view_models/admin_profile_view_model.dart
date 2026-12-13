import 'package:flutter/foundation.dart';

import '../../../../data/repositories/admin_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/admin_models.dart';
import '../../../../domain/models/user_profile.dart';

/// Mengelola data profil admin, riwayat aktivitas, dan proses logout (A05).
class AdminProfileViewModel extends ChangeNotifier {
  AdminProfileViewModel({
    AdminRepository? adminRepository,
    AuthRepository? authRepository,
    ProfileRepository? profileRepository,
  })  : _adminRepository = adminRepository ?? AdminRepository.shared,
        _authRepository = authRepository ?? AuthRepository(),
        _profileRepository = profileRepository ?? ProfileRepository() {
    _adminRepository.addListener(_onRepoChanged);
    _loadAdminInfo();
  }

  final AdminRepository _adminRepository;
  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;

  UserProfile _profile = const UserProfile(
    name: 'Admin Hakando',
    email: 'admin@hakando.id',
    role: 'admin',
    phone: '0812-3456-7890',
    membershipLabel: 'Admin Toko',
    pets: [],
  );

  UserProfile get profile => _profile;

  bool _isVerifiedOnline = true;
  bool get isVerifiedOnline => _isVerifiedOnline;

  bool _isLoggingOut = false;
  bool get isLoggingOut => _isLoggingOut;

  int get unreadNotificationCount => _adminRepository.unreadNotificationCount;
  List<AdminActivityLog> get activities => _adminRepository.activities;

  Future<void> _loadAdminInfo() async {
    try {
      final fetched = await _profileRepository.fetchProfile(existingPets: const []);
      _profile = fetched.copyWith(
        role: 'admin',
        membershipLabel: 'Admin Toko',
        phone: (fetched.phone != null && fetched.phone!.trim().isNotEmpty)
            ? fetched.phone
            : '0812-3456-7890',
      );
      _isVerifiedOnline = true;
      notifyListeners();
    } catch (_) {
      final cached = await _profileRepository.getCachedProfile();
      if (cached != null) {
        _profile = cached.copyWith(
          role: 'admin',
          membershipLabel: 'Admin Toko',
          phone: (cached.phone != null && cached.phone!.trim().isNotEmpty)
              ? cached.phone
              : '0812-3456-7890',
        );
        notifyListeners();
      }
    }
  }

  void updateLocalProfile({required String name, required String phone}) {
    _profile = _profile.copyWith(
      name: name.trim().isEmpty ? _profile.name : name.trim(),
      phone: phone.trim().isEmpty ? _profile.phone : phone.trim(),
    );
    notifyListeners();
  }

  Future<void> logout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;
    notifyListeners();
    try {
      await _authRepository.logout();
    } finally {
      _isLoggingOut = false;
      notifyListeners();
    }
  }

  void _onRepoChanged() => notifyListeners();

  @override
  void dispose() {
    _adminRepository.removeListener(_onRepoChanged);
    super.dispose();
  }
}