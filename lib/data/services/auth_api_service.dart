import 'api_client.dart';

/// Layanan API untuk autentikasi pengguna (Login & Logout).
class AuthApiService {
  AuthApiService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<JsonMap> login({
    required String email,
    required String password,
  }) {
    return _apiClient.post(
      '/login',
      body: {
        'email': email,
        'password': password,
      },
    );
  }

  Future<void> logout() async {
    await _apiClient.post('/logout', requiresAuth: true);
  }
}