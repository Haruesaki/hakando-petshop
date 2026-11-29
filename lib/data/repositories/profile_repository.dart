import '../../domain/models/user_profile.dart';
import '../models/user_profile_dto.dart';
import '../services/profile_api_service.dart';

/// Mengelola pengambilan dan pembaruan data profil dari API.
class ProfileRepository {
  ProfileRepository({ProfileApiService? profileApiService})
      : _profileApiService = profileApiService ?? ProfileApiService();

  final ProfileApiService _profileApiService;

  Future<UserProfile> fetchProfile({required List<PetItem> existingPets}) async {
    final json = await _profileApiService.getProfile();
    final dto = UserProfileDto.fromJson(json);
    return dto.toDomain(existingPets: existingPets);
  }
}