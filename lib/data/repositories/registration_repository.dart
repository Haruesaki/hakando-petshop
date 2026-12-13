import '../models/auth_response.dart';
import '../services/auth_api_service.dart';
import '../services/token_storage_service.dart';
import 'auth_repository.dart';

/// Mengelola proses registrasi akun baru dan persistensi sesi autentikasi.
class RegistrationRepository {
  RegistrationRepository({
    AuthApiService? authApiService,
    TokenStorageService? tokenStorage,
  })  : _authApiService = authApiService ?? AuthApiService(),
        _tokenStorage = tokenStorage ?? TokenStorageService();

  final AuthApiService _authApiService;
  final TokenStorageService _tokenStorage;

  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    String? passwordConfirmation,
    String? phone,
    bool rememberMe = false,
  }) async {
    final json = await _authApiService.register(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      phone: phone,
    );

    return AuthRepository.finalizeAuthSession(
      json,
      tokenStorage: _tokenStorage,
      rememberMe: rememberMe,
    );
  }
}
