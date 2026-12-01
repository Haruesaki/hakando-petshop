import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/services/connectivity_service.dart';
import '../../../../domain/models/startup_session_result.dart';
import '../../../../domain/models/user_profile.dart';

/// Mengelola state UI, status verifikasi sesi online/offline, dan interaksi
/// untuk layar 03 - Profil.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    String? initialEmail,
    UserProfile? initialProfile,
    bool initialOffline = false,
    bool initialVerifiedOnline = false,
    String? initialStatusMessage,
    AuthRepository? authRepository,
    ConnectivityService? connectivityService,
  })  : _authRepository = authRepository ?? AuthRepository(),
        _connectivityService = connectivityService ?? ConnectivityService(),
        _isOffline = initialOffline,
        _isVerifiedOnline = initialVerifiedOnline && !initialOffline,
        _profile = _buildInitialProfile(
          initialEmail: initialEmail,
          initialProfile: initialProfile,
        );

  static const List<PetItem> _defaultPets = [
    PetItem(id: '1', name: 'Mochi', breed: 'Kucing Persia'),
    PetItem(id: '2', name: 'Bobi', breed: 'Anjing Pudel'),
  ];

  static UserProfile _buildInitialProfile({
    String? initialEmail,
    UserProfile? initialProfile,
  }) {
    if (initialProfile != null) {
      return initialProfile.pets.isEmpty
          ? initialProfile.copyWith(pets: _defaultPets)
          : initialProfile;
    }

    return UserProfile(
      name: 'Memuat...',
      email: (initialEmail != null && initialEmail.trim().isNotEmpty)
          ? initialEmail.trim()
          : '',
      membershipLabel: 'Sahabat Hakando',
      hasUnreadNotification: true,
      pets: _defaultPets,
    );
  }

  final AuthRepository _authRepository;
  final ConnectivityService _connectivityService;

  StreamSubscription<bool>? _connectivitySubscription;

  UserProfile _profile;
  UserProfile get profile => _profile;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isVerifyingSession = false;
  bool get isVerifyingSession => _isVerifyingSession;

  bool _isLoggingOut = false;
  bool get isLoggingOut => _isLoggingOut;

  bool _isOffline;
  bool get isOffline => _isOffline;

  bool _isVerifiedOnline;
  bool get isVerifiedOnline => _isVerifiedOnline;

  /// Akses penuh aplikasi hanya terbuka setelah token terverifikasi online.
  bool get hasFullAccess => !_isOffline && _isVerifiedOnline;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _shouldRedirectToLogin = false;
  bool get shouldRedirectToLogin => _shouldRedirectToLogin;

  String? _sessionRedirectMessage;
  String? get sessionRedirectMessage => _sessionRedirectMessage;

  bool _justVerifiedOnline = false;
  bool get justVerifiedOnline => _justVerifiedOnline;

  int _selectedNavIndex = 3;
  int get selectedNavIndex => _selectedNavIndex;

  /// Memulai pemantauan perubahan konektivitas jaringan (offline -> online).
  void startMonitoring() {
    _connectivitySubscription?.cancel();
    try {
      _connectivitySubscription =
          _connectivityService.onConnectivityChanged.listen((isConnected) {
        if (isConnected && !hasFullAccess) {
          unawaited(verifyAndRefreshSession());
        }
      });
    } catch (_) {
      // Abaikan jika plugin connectivity tidak tersedia pada environment test.
    }
  }

  /// Dipanggil saat aplikasi kembali aktif (foreground) untuk memastikan sesi tetap sah.
  Future<void> onAppResumed() async {
    if (!hasFullAccess) {
      await verifyAndRefreshSession();
    }
  }

  /// Memuat profil awal atau refresh manual dari pull-to-refresh.
  Future<void> loadProfile() async {
    await verifyAndRefreshSession();
  }

  /// Memverifikasi token ke backend via AuthRepository lalu menyinkronkan profil.
  Future<void> verifyAndRefreshSession() async {
    if (_isVerifyingSession || _isLoggingOut) return;

    final wasOffline = _isOffline;
    _isVerifyingSession = true;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authRepository.verifyStartupSession(
        existingPets: _profile.pets,
      );

      switch (result.status) {
        case StartupSessionStatus.authenticatedOnline:
          _isOffline = false;
          _isVerifiedOnline = true;
          _errorMessage = null;
          _shouldRedirectToLogin = false;
          if (result.profile != null) {
            final nextPets = result.profile!.pets.isEmpty
                ? _profile.pets
                : result.profile!.pets;
            _profile = result.profile!.copyWith(
              pets: nextPets,
              hasUnreadNotification: _profile.hasUnreadNotification,
            );
          }
          if (wasOffline) {
            _justVerifiedOnline = true;
          }
        case StartupSessionStatus.authenticatedOffline:
          _isOffline = true;
          _isVerifiedOnline = false;
          _errorMessage = null;
          if (result.profile != null) {
            final nextPets = result.profile!.pets.isEmpty
                ? _profile.pets
                : result.profile!.pets;
            _profile = result.profile!.copyWith(
              pets: nextPets,
              hasUnreadNotification: _profile.hasUnreadNotification,
            );
          }
        case StartupSessionStatus.unauthenticated:
          _isVerifiedOnline = false;
          _shouldRedirectToLogin = true;
          _sessionRedirectMessage = result.message ??
              'Sesi login Anda telah berakhir. Silakan masuk kembali.';
      }
    } catch (_) {
      _isOffline = true;
      _isVerifiedOnline = false;
    } finally {
      _isVerifyingSession = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  void consumeVerifiedOnlineNotice() {
    _justVerifiedOnline = false;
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
    if (!hasFullAccess) return;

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

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
