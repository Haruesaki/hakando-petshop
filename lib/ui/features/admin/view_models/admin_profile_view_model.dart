import 'package:flutter/foundation.dart';

import '../../../../data/repositories/admin_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../data/services/api_client.dart';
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

  bool _isVerifiedOnline = false;
  bool get isVerifiedOnline => _isVerifiedOnline;

  bool _isSavingProfile = false;
  bool get isSavingProfile => _isSavingProfile;

  bool _isLoggingOut = false;
  bool get isLoggingOut => _isLoggingOut;

  bool _disposed = false;

  bool get isSyncing => _adminRepository.isSyncing;
  int get unreadNotificationCount => _adminRepository.unreadNotificationCount;
  List<AdminActivityLog> get activities => _adminRepository.activities;

  Future<void> refreshData({bool force = true}) async {
    await Future.wait([
      _loadAdminInfo(),
      _adminRepository.syncFromApi(force: force),
    ]);
  }

  Future<void> refreshActivities({bool force = false}) {
    return _adminRepository.syncFromApi(force: force);
  }

  Future<void> _loadAdminInfo() async {
    try {
      final fetched =
          await _profileRepository.fetchProfile(existingPets: const []);
      if (_disposed) return;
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
      if (_disposed) return;
      if (cached != null) {
        _profile = cached.copyWith(
          role: 'admin',
          membershipLabel: 'Admin Toko',
          phone: (cached.phone != null && cached.phone!.trim().isNotEmpty)
              ? cached.phone
              : '0812-3456-7890',
        );
      }
      _isVerifiedOnline = false;
      notifyListeners();
    }
  }

  Future<String?> updateAdminProfile({
    required String name,
    String? phone,
    String? address,
    String? city,
    String? province,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      return 'Nama admin wajib diisi.';
    }
    if (_isSavingProfile) return null;

    _isSavingProfile = true;
    notifyListeners();
    try {
      final cleanPhone = phone?.trim();
      final cleanAddress = address?.trim();
      final cleanCity = city?.trim();
      final cleanProvince = province?.trim();
      final updated = await _profileRepository.updateProfile(
        name: trimmedName,
        fullName: trimmedName,
        phone:
            (cleanPhone != null && cleanPhone.isNotEmpty) ? cleanPhone : null,
        address: (cleanAddress != null && cleanAddress.isNotEmpty)
            ? cleanAddress
            : null,
        city: (cleanCity != null && cleanCity.isNotEmpty) ? cleanCity : null,
        province: (cleanProvince != null && cleanProvince.isNotEmpty)
            ? cleanProvince
            : null,
        existingPets: _profile.pets,
      );
      if (_disposed) return null;
      final resolvedAvatarUrl =
          (updated.avatarUrl != null && updated.avatarUrl!.trim().isNotEmpty)
              ? updated.avatarUrl
              : _profile.avatarUrl;
      _profile = updated.copyWith(
        role: 'admin',
        membershipLabel: 'Admin Toko',
        avatarUrl: resolvedAvatarUrl,
        phone: (updated.phone != null && updated.phone!.trim().isNotEmpty)
            ? updated.phone
            : ((cleanPhone != null && cleanPhone.isNotEmpty)
                ? cleanPhone
                : _profile.phone),
      );
      _isVerifiedOnline = true;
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

  Future<String?> uploadAvatarBytes(
    List<int> fileBytes, {
    String? filename,
    String? filePath,
  }) async {
    final hasBytes = fileBytes.isNotEmpty;
    final hasPath = filePath != null && filePath.trim().isNotEmpty;
    if (!hasBytes && !hasPath) {
      return 'Berkas foto profil wajib dipilih.';
    }
    if (_isSavingProfile) return null;

    _isSavingProfile = true;
    notifyListeners();
    try {
      final url = await _profileRepository.uploadAvatar(
        filePath: hasPath ? filePath.trim() : null,
        fileBytes: hasBytes ? fileBytes : null,
        filename: filename,
      );
      if (_disposed) return null;
      final trimmedUrl = url?.trim();
      if (trimmedUrl != null && trimmedUrl.isNotEmpty) {
        final effectiveUrl = trimmedUrl == _profile.avatarUrl?.trim()
            ? _appendCacheBuster(trimmedUrl)
            : trimmedUrl;
        _profile = _profile.copyWith(avatarUrl: effectiveUrl);
      } else {
        try {
          final refreshed = await _profileRepository.fetchProfile(
            existingPets: _profile.pets,
          );
          if (!_disposed) {
            _profile = refreshed.copyWith(
              role: 'admin',
              membershipLabel: 'Admin Toko',
              phone:
                  (refreshed.phone != null && refreshed.phone!.trim().isNotEmpty)
                      ? refreshed.phone
                      : _profile.phone,
            );
          }
        } catch (_) {
          // Pertahankan state profil saat ini bila fallback fetch gagal.
        }
      }
      _isVerifiedOnline = true;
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

  Future<String?> deleteAdminAvatar() async {
    if (_isSavingProfile) return null;

    _isSavingProfile = true;
    notifyListeners();
    try {
      await _profileRepository.deleteAvatar();
      if (_disposed) return null;
      _profile = UserProfile(
        name: _profile.name,
        email: _profile.email,
        role: 'admin',
        membershipLabel: 'Admin Toko',
        pets: _profile.pets,
        phone: _profile.phone,
        avatarUrl: null,
        address: _profile.address,
        city: _profile.city,
        province: _profile.province,
        hasUnreadNotification: _profile.hasUnreadNotification,
      );
      _isVerifiedOnline = true;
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

  Future<void> logout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;
    notifyListeners();
    try {
      await _authRepository.logout();
    } finally {
      _isLoggingOut = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  static String _appendCacheBuster(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    final nextQuery = Map<String, String>.from(uri.queryParameters)
      ..['v'] = DateTime.now().millisecondsSinceEpoch.toString();
    return uri.replace(queryParameters: nextQuery).toString();
  }

  void _onRepoChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _adminRepository.removeListener(_onRepoChanged);
    super.dispose();
  }
}