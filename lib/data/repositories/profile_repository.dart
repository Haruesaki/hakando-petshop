import '../../domain/models/user_profile.dart';
import '../models/user_profile_dto.dart';
import '../services/profile_api_service.dart';
import '../services/token_storage_service.dart';

/// Mengelola pengambilan, pembaruan, dan cache offline data profil pengguna.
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

    try {
      await _tokenStorage.saveCachedProfile(profile);
    } catch (_) {
      // Kegagalan menulis cache lokal tidak membatalkan data profil dari server.
    }

    return profile;
  }

  Future<UserProfile?> getCachedProfile() async {
    try {
      return await _tokenStorage.getCachedProfile();
    } catch (_) {
      return null;
    }
  }
}
