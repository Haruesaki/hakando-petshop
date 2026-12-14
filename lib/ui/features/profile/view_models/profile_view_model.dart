import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/catalog_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/connectivity_service.dart';
import '../../../../domain/models/startup_session_result.dart';
import '../../../../domain/models/user_profile.dart';

/// Data berkas avatar terpilih dari galeri atau mock test.
class SelectedAvatarFile {
  const SelectedAvatarFile({
    required this.bytes,
    required this.filename,
  });

  final List<int> bytes;
  final String filename;
}

/// Callback pengambil berkas avatar untuk memudahkan injeksi saat pengujian.
typedef AvatarPickerCallback = Future<SelectedAvatarFile?> Function();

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
    ProfileRepository? profileRepository,
    CatalogRepository? catalogRepository,
    ConnectivityService? connectivityService,
    this.onPickAvatar,
    this.imagePicker,
  })  : _authRepository = authRepository ?? AuthRepository(),
        _profileRepository = profileRepository ?? ProfileRepository(),
        _catalogRepository = catalogRepository ?? CatalogRepository.shared,
        _connectivityService = connectivityService ?? ConnectivityService(),
        _isOffline = initialOffline,
        _isVerifiedOnline = initialVerifiedOnline && !initialOffline,
        _profile = _buildInitialProfile(
          initialEmail: initialEmail,
          initialProfile: initialProfile,
        ) {
    _catalogRepository.cartCountListenable.addListener(_onCartCountChanged);
    if (_isVerifiedOnline && !_isOffline) {
      unawaited(_catalogRepository.syncCartFromApi());
    }
  }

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
  final ProfileRepository _profileRepository;
  final CatalogRepository _catalogRepository;
  final ConnectivityService _connectivityService;
  final AvatarPickerCallback? onPickAvatar;
  final ImagePicker? imagePicker;

  StreamSubscription<bool>? _connectivitySubscription;
  bool _disposed = false;

  UserProfile _profile;
  UserProfile get profile => _profile;

  int get cartCount => _catalogRepository.cartCount;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isVerifyingSession = false;
  bool get isVerifyingSession => _isVerifyingSession;

  bool _isSavingProfile = false;
  bool get isSavingProfile => _isSavingProfile;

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
          unawaited(_catalogRepository.syncCartFromApi());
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

  /// Memperbarui data profil pengguna ke `PUT /profile` sambil mempertahankan daftar hewan peliharaan.
  Future<String?> updateUserProfile({
    required String fullName,
    String? phone,
    String? address,
    String? city,
    String? province,
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    if (_isSavingProfile || _disposed) return null;

    _isSavingProfile = true;
    notifyListeners();

    try {
      final updated = await _profileRepository.updateProfile(
        name: trimmedName,
        fullName: trimmedName,
        phone: _normalizeOptionalField(phone),
        address: _normalizeOptionalField(address),
        city: _normalizeOptionalField(city),
        province: _normalizeOptionalField(province),
        existingPets: _profile.pets,
      );
      if (_disposed) return null;

      final resolvedAvatarUrl =
          (updated.avatarUrl != null && updated.avatarUrl!.trim().isNotEmpty)
              ? updated.avatarUrl
              : _profile.avatarUrl;
      _profile = updated.copyWith(
        avatarUrl: resolvedAvatarUrl,
        pets: updated.pets.isEmpty ? _profile.pets : updated.pets,
        hasUnreadNotification: _profile.hasUnreadNotification,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    } finally {
      _isSavingProfile = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  /// Memilih berkas foto avatar dari galeri atau callback uji.
  Future<SelectedAvatarFile?> pickAvatarFile() async {
    final override = onPickAvatar;
    if (override != null) {
      return override();
    }

    final picker = imagePicker ?? ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    final filename = picked.name.trim().isNotEmpty ? picked.name : 'avatar.jpg';
    return SelectedAvatarFile(bytes: bytes, filename: filename);
  }

  /// Mengunggah foto avatar baru dari byte berkas ke server.
  Future<String?> uploadAvatarBytes({
    required List<int> bytes,
    required String filename,
  }) {
    return _uploadAvatar(
      () => _profileRepository.uploadAvatar(
        fileBytes: bytes,
        filename: filename,
      ),
    );
  }

  /// Mengunggah foto avatar baru dari path berkas lokal ke server.
  Future<String?> uploadAvatarFile(String path, String filename) {
    return _uploadAvatar(
      () => _profileRepository.uploadAvatar(
        filePath: path,
        filename: filename,
      ),
    );
  }

  Future<String?> _uploadAvatar(Future<String?> Function() uploader) async {
    if (_isSavingProfile || _disposed) return null;

    _isSavingProfile = true;
    notifyListeners();

    try {
      final url = await uploader();
      if (_disposed) return null;

      if (url != null && url.trim().isNotEmpty) {
        _profile = _profile.copyWith(avatarUrl: url.trim());
      } else {
        try {
          final refreshed = await _profileRepository.fetchProfile(
            existingPets: _profile.pets,
          );
          if (!_disposed) {
            _profile = refreshed.copyWith(
              pets: refreshed.pets.isEmpty ? _profile.pets : refreshed.pets,
              hasUnreadNotification: _profile.hasUnreadNotification,
            );
          }
        } catch (_) {
          // Pertahankan state profil saat ini bila fallback fetch tidak tersedia.
        }
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    } finally {
      _isSavingProfile = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  /// Menghapus foto avatar pengguna di server dan mereset `avatarUrl` lokal.
  Future<String?> deleteUserAvatar() async {
    if (_isSavingProfile || _disposed) return null;

    _isSavingProfile = true;
    notifyListeners();

    try {
      await _profileRepository.deleteAvatar();
      if (_disposed) return null;

      _profile = UserProfile(
        name: _profile.name,
        email: _profile.email,
        role: _profile.role,
        membershipLabel: _profile.membershipLabel,
        pets: _profile.pets,
        phone: _profile.phone,
        avatarUrl: null,
        address: _profile.address,
        city: _profile.city,
        province: _profile.province,
        hasUnreadNotification: _profile.hasUnreadNotification,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    } finally {
      _isSavingProfile = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  String? _normalizeOptionalField(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  void _onCartCountChanged() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _catalogRepository.cartCountListenable.removeListener(_onCartCountChanged);
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
