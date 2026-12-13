import '../../domain/models/user_profile.dart';
import '../models/api_parsing.dart';
import '../models/user_profile_dto.dart';
import '../services/api_config.dart';
import '../services/profile_api_service.dart';
import '../services/token_storage_service.dart';

/// Mengelola pengambilan, pembaruan, avatar, dan cache offline data profil pengguna.
class ProfileRepository {
  ProfileRepository({
    ProfileApiService? profileApiService,
    TokenStorageService? tokenStorage,
  })  : _profileApiService = profileApiService ?? ProfileApiService(),
        _tokenStorage = tokenStorage ?? TokenStorageService();

  final ProfileApiService _profileApiService;
  final TokenStorageService _tokenStorage;

  Future<UserProfile> fetchProfile({required List<PetItem> existingPets}) async {
    final json = await _profileApiService.getProfile();
    final dto = UserProfileDto.fromJson(json);
    final profile = dto.toDomain(existingPets: existingPets);
    await _safeCacheProfile(profile);
    return profile;
  }

  Future<UserProfile> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? fullName,
    String? gender,
    String? birthDate,
    String? address,
    String? city,
    String? province,
    String? postalCode,
    List<PetItem> existingPets = const [],
  }) async {
    final payload = <String, dynamic>{
      'name': ?name,
      'email': ?email,
      'phone': ?phone,
      'full_name': ?fullName,
      'gender': ?gender,
      'birth_date': ?birthDate,
      'address': ?address,
      'city': ?city,
      'province': ?province,
      'postal_code': ?postalCode,
    };

    final json = await _profileApiService.updateProfile(payload);
    final dto = UserProfileDto.fromJson(json);
    final profile = dto.toDomain(existingPets: existingPets);
    await _safeCacheProfile(profile);
    return profile;
  }

  Future<String?> uploadAvatar({
    String? filePath,
    List<int>? fileBytes,
    String? filename,
  }) async {
    final json = await _profileApiService.uploadAvatar(
      filePath: filePath,
      fileBytes: fileBytes,
      filename: filename,
    );

    final data = unwrapDataMap(json);
    final nestedProfile = data['profile'] is Map
        ? Map<String, dynamic>.from(data['profile'] as Map)
        : null;
    final nestedUser = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : null;

    final rawAvatar = pickNonEmptyString([
      data['avatar_url'],
      data['avatar'],
      nestedProfile?['avatar_url'],
      nestedProfile?['avatar'],
      nestedUser?['avatar_url'],
      nestedUser?['avatar'],
    ]);
    final resolvedUrl = ApiConfig.resolveStorageUrl(rawAvatar);

    if (resolvedUrl != null) {
      final cached = await getCachedProfile();
      if (cached != null) {
        await _safeCacheProfile(cached.copyWith(avatarUrl: resolvedUrl));
      }
    }

    return resolvedUrl;
  }

  Future<void> deleteAvatar() async {
    await _profileApiService.deleteAvatar();

    final cached = await getCachedProfile();
    if (cached != null) {
      await _safeCacheProfile(
        UserProfile(
          name: cached.name,
          email: cached.email,
          role: cached.role,
          membershipLabel: cached.membershipLabel,
          pets: cached.pets,
          phone: cached.phone,
          avatarUrl: null,
          address: cached.address,
          city: cached.city,
          province: cached.province,
          hasUnreadNotification: cached.hasUnreadNotification,
        ),
      );
    }
  }

  Future<UserProfile?> getCachedProfile() async {
    try {
      return await _tokenStorage.getCachedProfile();
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeCacheProfile(UserProfile profile) async {
    try {
      await _tokenStorage.saveCachedProfile(profile);
    } catch (_) {
      // Kegagalan menulis cache lokal tidak membatalkan data profil dari server.
    }
  }
}
