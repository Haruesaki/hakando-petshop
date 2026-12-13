import 'api_client.dart';

/// Layanan API untuk autentikasi pengguna (Login, Register, & Logout).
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

  Future<JsonMap> register({
    required String name,
    required String email,
    required String password,
    String? passwordConfirmation,
    String? phone,
  }) {
    final body = <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation ?? password,
    };
    final trimmedPhone = phone?.trim();
    if (trimmedPhone != null && trimmedPhone.isNotEmpty) {
      body['phone'] = trimmedPhone;
    }

    return _apiClient.post(
      '/register',
      body: body,
    );
  }

  Future<void> logout() async {
    await _apiClient.post('/logout', requiresAuth: true);
  }
}