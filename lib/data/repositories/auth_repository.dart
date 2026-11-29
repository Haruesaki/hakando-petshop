import '../models/auth_response.dart';
import '../services/api_client.dart';
import '../services/auth_api_service.dart';
import '../services/token_storage_service.dart';

/// Mengelola proses autentikasi dan penyimpanan token sesi pengguna.
class AuthRepository {
  AuthRepository({
    AuthApiService? authApiService,
    TokenStorageService? tokenStorage,
  })  : _authApiService = authApiService ?? AuthApiService(),
        _tokenStorage = tokenStorage ?? TokenStorageService();

  final AuthApiService _authApiService;
  final TokenStorageService _tokenStorage;

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final json = await _authApiService.login(
      email: email,
      password: password,
    );
    final authResponse = AuthResponse.fromJson(json);

    if (authResponse.token.isEmpty) {
      throw const ApiException('Token autentikasi tidak diterima dari server.');
    }

    await _tokenStorage.saveToken(authResponse.token);
    return authResponse;
  }

  Future<void> logout() async {
    try {
      await _authApiService.logout();
    } finally {
      // Pastikan token lokal tetap dihapus meski request server gagal/expired.
      await _tokenStorage.clearToken();
    }
  }
}