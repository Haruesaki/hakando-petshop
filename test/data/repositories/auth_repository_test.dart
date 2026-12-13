import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/repositories/auth_repository.dart';
import 'package:hakando/data/repositories/profile_repository.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/auth_api_service.dart';
import 'package:hakando/data/services/profile_api_service.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:hakando/domain/models/startup_session_result.dart';
import 'package:hakando/domain/models/user_profile.dart';

class _FakeAuthApiService extends AuthApiService {
  _FakeAuthApiService({this.loginResponse});

  final JsonMap? loginResponse;

  @override
  Future<JsonMap> login({
    required String email,
    required String password,
  }) async {
    return loginResponse ??
        {
          'success': true,
          'data': {
            'token': '14|sanctum-token-valid',
            'user': {
              'name': 'Budi Santoso',
              'email': email,
            },
          },
        };
  }

  @override
  Future<void> logout() async {}
}

class _FakeProfileApiService extends ProfileApiService {
  _FakeProfileApiService({this.errorToThrow});

  ApiException? errorToThrow;

  @override
  Future<JsonMap> getProfile() async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return {
      'success': true,
      'data': {
        'user': {
          'name': 'Budi Santoso',
          'email': 'budi@example.com',
        },
        'profile': {
          'full_name': 'Budi Santoso',
          'city': 'Bandar Lampung',
        },
      },
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('verifyStartupSession mengembalikan unauthenticated saat token kosong',
      () async {
    final storage = TokenStorageService();
    final repo = AuthRepository(
      authApiService: _FakeAuthApiService(),
      tokenStorage: storage,
      profileRepository: ProfileRepository(
        profileApiService: _FakeProfileApiService(),
        tokenStorage: storage,
      ),
    );

    final result = await repo.verifyStartupSession();
    expect(result.status, StartupSessionStatus.unauthenticated);
  });

  test('login dengan rememberMe=false kedaluwarsa setelah 12 jam dan menghapus token',
      () async {
    var now = DateTime.utc(2026, 12, 1, 9, 0, 0);
    final storage = TokenStorageService(nowProvider: () => now);
    final profileApi = _FakeProfileApiService();
    final repo = AuthRepository(
      authApiService: _FakeAuthApiService(),
      tokenStorage: storage,
      profileRepository: ProfileRepository(
        profileApiService: profileApi,
        tokenStorage: storage,
      ),
    );

    await repo.login(
      email: 'budi@example.com',
      password: 'password123',
      rememberMe: false,
    );

    now = DateTime.utc(2026, 12, 1, 20, 0, 0);
    final stillValid = await repo.verifyStartupSession();
    expect(stillValid.status, StartupSessionStatus.authenticatedOnline);
    expect(stillValid.profile?.email, 'budi@example.com');

    now = DateTime.utc(2026, 12, 1, 21, 0, 1);
    final expired = await repo.verifyStartupSession();
    expect(expired.status, StartupSessionStatus.unauthenticated);
    expect(await storage.getToken(), isNull);
  });

  test('login dengan rememberMe=true tetap memverifikasi ke server tanpa batas 12 jam',
      () async {
    var now = DateTime.utc(2026, 12, 1, 9, 0, 0);
    final storage = TokenStorageService(nowProvider: () => now);
    final profileApi = _FakeProfileApiService();
    final repo = AuthRepository(
      authApiService: _FakeAuthApiService(),
      tokenStorage: storage,
      profileRepository: ProfileRepository(
        profileApiService: profileApi,
        tokenStorage: storage,
      ),
    );

    await repo.login(
      email: 'budi@example.com',
      password: 'password123',
      rememberMe: true,
    );

    now = DateTime.utc(2026, 12, 10, 9, 0, 0);
    final verified = await repo.verifyStartupSession();
    expect(verified.status, StartupSessionStatus.authenticatedOnline);
    expect(verified.rememberMe, isTrue);
  });

  test('verifyStartupSession menghapus token jika server mengembalikan 401',
      () async {
    final storage = TokenStorageService();
    await storage.saveSession(token: 'revoked-token', rememberMe: true);
    final repo = AuthRepository(
      authApiService: _FakeAuthApiService(),
      tokenStorage: storage,
      profileRepository: ProfileRepository(
        profileApiService: _FakeProfileApiService(
          errorToThrow: const ApiException(
            'Token dicabut.',
            statusCode: 401,
          ),
        ),
        tokenStorage: storage,
      ),
    );

    final result = await repo.verifyStartupSession();
    expect(result.status, StartupSessionStatus.unauthenticated);
    expect(await storage.getToken(), isNull);
  });

  test('verifyStartupSession fallback ke authenticatedOffline dengan cache saat jaringan offline',
      () async {
    final storage = TokenStorageService();
    await storage.saveSession(token: 'valid-token', rememberMe: true);
    await storage.saveCachedProfile(
      const UserProfile(
        name: 'Budi Cache',
        email: 'budi@example.com',
        membershipLabel: 'Sahabat Hakando',
        pets: [],
      ),
    );

    final repo = AuthRepository(
      authApiService: _FakeAuthApiService(),
      tokenStorage: storage,
      profileRepository: ProfileRepository(
        profileApiService: _FakeProfileApiService(
          errorToThrow: const ApiException(
            'Tidak dapat terhubung ke server.',
            isNetworkError: true,
          ),
        ),
        tokenStorage: storage,
      ),
    );

    final result = await repo.verifyStartupSession();
    expect(result.status, StartupSessionStatus.authenticatedOffline);
    expect(result.isOffline, isTrue);
    expect(result.profile?.name, 'Budi Cache');
    expect(await storage.getToken(), 'valid-token');
  });

  test('login melempar ApiException saat token dari server kosong', () async {
    final storage = TokenStorageService();
    final repo = AuthRepository(
      authApiService: _FakeAuthApiService(
        loginResponse: {
          'success': true,
          'data': {
            'token': '   ',
            'user': {
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
            },
          },
        },
      ),
      tokenStorage: storage,
      profileRepository: ProfileRepository(
        profileApiService: _FakeProfileApiService(),
        tokenStorage: storage,
      ),
    );

    await expectLater(
      repo.login(
        email: 'budi@example.com',
        password: 'password123',
      ),
      throwsA(isA<ApiException>()),
    );
    expect(await storage.getToken(), isNull);
  });
}
