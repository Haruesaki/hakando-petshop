import '../../domain/models/startup_session_result.dart';
import '../../domain/models/user_profile.dart';
import '../models/auth_response.dart';
import '../services/api_client.dart';
import '../services/auth_api_service.dart';
import '../services/token_storage_service.dart';
import 'profile_repository.dart';

/// Mengelola proses autentikasi, penyimpanan token sesi, dan verifikasi backend.
class AuthRepository {
  AuthRepository({
    AuthApiService? authApiService,
    TokenStorageService? tokenStorage,
    ProfileRepository? profileRepository,
  })  : _authApiService = authApiService ?? AuthApiService(),
        _tokenStorage = tokenStorage ?? TokenStorageService(),
        _profileRepository = profileRepository ??
            ProfileRepository(tokenStorage: tokenStorage);

  final AuthApiService _authApiService;
  final TokenStorageService _tokenStorage;
  final ProfileRepository _profileRepository;

  Future<AuthResponse> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final json = await _authApiService.login(
      email: email,
      password: password,
    );
    return finalizeAuthSession(
      json,
      tokenStorage: _tokenStorage,
      rememberMe: rememberMe,
    );
  }

  /// Memvalidasi token lalu menyimpan sesi dan cache profil awal dari respons autentikasi.
  static Future<AuthResponse> finalizeAuthSession(
    JsonMap json, {
    required TokenStorageService tokenStorage,
    required bool rememberMe,
  }) async {
    final authResponse = AuthResponse.fromJson(json);

    if (authResponse.token.isEmpty) {
      throw const ApiException('Token autentikasi tidak diterima dari server.');
    }

    await tokenStorage.saveSession(
      token: authResponse.token,
      rememberMe: rememberMe,
    );

    if (authResponse.user != null) {
      try {
        await tokenStorage.saveCachedProfile(
          authResponse.user!.toDomain(existingPets: const []),
        );
      } catch (_) {
        // Abaikan error cache awal agar tidak menggagalkan proses autentikasi.
      }
    }

    return authResponse;
  }

  /// Memverifikasi sesi lokal & melakukan validasi token langsung ke backend.
  Future<StartupSessionResult> verifyStartupSession({
    List<PetItem> existingPets = const [],
  }) async {
    final session = await _safeGetSession();
    if (session == null || session.token.trim().isEmpty) {
      return const StartupSessionResult(
        status: StartupSessionStatus.unauthenticated,
      );
    }

    if (session.isExpiredAt(_tokenStorage.currentTimeUtc())) {
      await _safeClearToken();
      return StartupSessionResult(
        status: StartupSessionStatus.unauthenticated,
        message: 'Sesi 12 jam Anda telah berakhir. Silakan masuk kembali.',
        rememberMe: session.rememberMe,
      );
    }

    try {
      final profile = await _profileRepository.fetchProfile(
        existingPets: existingPets,
      );
      return StartupSessionResult(
        status: StartupSessionStatus.authenticatedOnline,
        profile: profile,
        rememberMe: session.rememberMe,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _safeClearToken();
        return StartupSessionResult(
          status: StartupSessionStatus.unauthenticated,
          message: e.message,
          rememberMe: session.rememberMe,
        );
      }

      final cachedProfile = await _profileRepository.getCachedProfile();
      return StartupSessionResult(
        status: StartupSessionStatus.authenticatedOffline,
        profile: cachedProfile,
        message: e.message,
        rememberMe: session.rememberMe,
      );
    } catch (_) {
      final cachedProfile = await _profileRepository.getCachedProfile();
      return StartupSessionResult(
        status: StartupSessionStatus.authenticatedOffline,
        profile: cachedProfile,
        message: 'Mode offline aktif. Verifikasi menunggu koneksi internet.',
        rememberMe: session.rememberMe,
      );
    }
  }

  Future<void> logout() async {
    try {
      await _authApiService.logout();
    } finally {
      // Pastikan token lokal tetap dihapus meski request server gagal/expired.
      await _safeClearToken();
    }
  }

  Future<AuthSessionRecord?> _safeGetSession() async {
    try {
      return await _tokenStorage.getSession();
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeClearToken() async {
    try {
      await _tokenStorage.clearToken();
    } catch (_) {
      // Abaikan kegagalan hapus storage agar alur logout/redirect tidak macet.
    }
  }
}
