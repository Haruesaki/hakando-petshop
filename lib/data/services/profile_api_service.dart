import 'api_client.dart';

/// Layanan API untuk mengambil dan memperbarui profil pengguna.
class ProfileApiService {
  ProfileApiService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<JsonMap> getProfile() {
    return _apiClient.get('/profile', requiresAuth: true);
  }

  Future<JsonMap> updateProfile(JsonMap payload) {
    return _apiClient.put(
      '/profile',
      body: payload,
      requiresAuth: true,
    );
  }
}