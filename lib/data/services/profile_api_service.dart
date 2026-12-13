import 'api_client.dart';

/// Layanan API untuk mengambil, memperbarui profil, serta mengelola avatar pengguna.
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

  Future<JsonMap> uploadAvatar({
    String? filePath,
    List<int>? fileBytes,
    String? filename,
  }) async {
    final hasBytes = fileBytes != null && fileBytes.isNotEmpty;
    final hasPath = filePath != null && filePath.trim().isNotEmpty;
    if (!hasBytes && !hasPath) {
      throw const ApiException('Berkas avatar wajib dipilih.');
    }

    final resolvedFilename = filename != null && filename.trim().isNotEmpty
        ? filename.trim()
        : 'avatar.jpg';

    return _apiClient.postMultipart(
      '/profile/avatar',
      fileField: 'avatar',
      filePath: hasPath ? filePath.trim() : null,
      fileBytes: hasBytes ? fileBytes : null,
      filename: resolvedFilename,
      requiresAuth: true,
    );
  }

  Future<JsonMap> deleteAvatar() {
    return _apiClient.delete('/profile/avatar', requiresAuth: true);
  }
}