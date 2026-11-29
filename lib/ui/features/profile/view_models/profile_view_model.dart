import 'package:flutter/foundation.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/user_profile.dart';

/// Mengelola state UI dan integrasi API untuk layar 03 - Profil.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    String? initialEmail,
    ProfileRepository? profileRepository,
    AuthRepository? authRepository,
  })  : _profileRepository = profileRepository ?? ProfileRepository(),
        _authRepository = authRepository ?? AuthRepository(),
        _profile = UserProfile(
          name: 'Memuat...',
          email: (initialEmail != null && initialEmail.trim().isNotEmpty)
              ? initialEmail.trim()
              : '',
          membershipLabel: 'Sahabat Hakando',
          hasUnreadNotification: true,
          pets: const [
            PetItem(id: '1', name: 'Mochi', breed: 'Kucing Persia'),
            PetItem(id: '2', name: 'Bobi', breed: 'Anjing Pudel'),
          ],
        );

  final ProfileRepository _profileRepository;
  final AuthRepository _authRepository;

  UserProfile _profile;
  UserProfile get profile => _profile;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoggingOut = false;
  bool get isLoggingOut => _isLoggingOut;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _selectedNavIndex = 3;
  int get selectedNavIndex => _selectedNavIndex;

  Future<void> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _profileRepository.fetchProfile(
        existingPets: _profile.pets,
      );
      _profile = fetched.copyWith(
        hasUnreadNotification: _profile.hasUnreadNotification,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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

  void selectNavTab(int index) {
    if (_selectedNavIndex == index) return;
    _selectedNavIndex = index;
    notifyListeners();
  }

  void markNotificationsRead() {
    if (!_profile.hasUnreadNotification) return;
    _profile = _profile.copyWith(hasUnreadNotification: false);
    notifyListeners();
  }

  void addPet({required String name, required String breed}) {
    final trimmedName = name.trim();
    final trimmedBreed = breed.trim();
    if (trimmedName.isEmpty || trimmedBreed.isEmpty) return;

    final updatedPets = List<PetItem>.from(_profile.pets)
      ..add(
        PetItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: trimmedName,
          breed: trimmedBreed,
        ),
      );
    _profile = _profile.copyWith(pets: updatedPets);
    notifyListeners();
  }
}