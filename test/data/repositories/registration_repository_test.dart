import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/repositories/registration_repository.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/auth_api_service.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeRegistrationAuthApiService extends AuthApiService {
  _FakeRegistrationAuthApiService({this.registerResponse});

  final JsonMap? registerResponse;
  String? lastName;
  String? lastEmail;
  String? lastPassword;
  String? lastPasswordConfirmation;
  String? lastPhone;

  @override
  Future<JsonMap> register({
    required String name,
    required String email,
    required String password,
    String? passwordConfirmation,
    String? phone,
  }) async {
    lastName = name;
    lastEmail = email;
    lastPassword = password;
    lastPasswordConfirmation = passwordConfirmation;
    lastPhone = phone;

    return registerResponse ??
        {
          'success': true,
          'data': {
            'token': '15|sanctum-register-token',
            'user': {
              'name': name,
              'email': email,
              'phone': ?phone,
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

  group('RegistrationRepository.register', () {
    test(
        'menyimpan token sesi, cache profil, dan meneruskan password_confirmation serta phone',
        () async {
      final storage = TokenStorageService();
      final authApi = _FakeRegistrationAuthApiService();
      final repo = RegistrationRepository(
        authApiService: authApi,
        tokenStorage: storage,
      );

      final result = await repo.register(
        name: 'Siti Rahma',
        email: 'siti@example.com',
        password: 'password123',
        passwordConfirmation: 'password123',
        phone: '08123456789',
        rememberMe: true,
      );

      expect(result.token, '15|sanctum-register-token');
      expect(authApi.lastName, 'Siti Rahma');
      expect(authApi.lastEmail, 'siti@example.com');
      expect(authApi.lastPassword, 'password123');
      expect(authApi.lastPasswordConfirmation, 'password123');
      expect(authApi.lastPhone, '08123456789');

      final session = await storage.getSession();
      expect(session?.token, '15|sanctum-register-token');
      expect(session?.rememberMe, isTrue);

      final cached = await storage.getCachedProfile();
      expect(cached?.name, 'Siti Rahma');
      expect(cached?.email, 'siti@example.com');
      expect(cached?.phone, '08123456789');
    });

    test('menggunakan batas kedaluwarsa 12 jam saat rememberMe=false',
        () async {
      final now = DateTime.utc(2026, 12, 1, 9, 0, 0);
      final storage = TokenStorageService(nowProvider: () => now);
      final repo = RegistrationRepository(
        authApiService: _FakeRegistrationAuthApiService(),
        tokenStorage: storage,
      );

      await repo.register(
        name: 'Siti Rahma',
        email: 'siti@example.com',
        password: 'password123',
        rememberMe: false,
      );

      final session = await storage.getSession();
      expect(session?.token, '15|sanctum-register-token');
      expect(session?.rememberMe, isFalse);
      expect(session?.expiresAt, now.add(const Duration(hours: 12)));
    });

    test('melempar ApiException saat token dari server kosong', () async {
      final storage = TokenStorageService();
      final authApi = _FakeRegistrationAuthApiService(
        registerResponse: {
          'success': true,
          'data': {
            'token': '   ',
            'user': {
              'name': 'Siti Rahma',
              'email': 'siti@example.com',
            },
          },
        },
      );
      final repo = RegistrationRepository(
        authApiService: authApi,
        tokenStorage: storage,
      );

      await expectLater(
        repo.register(
          name: 'Siti Rahma',
          email: 'siti@example.com',
          password: 'password123',
        ),
        throwsA(isA<ApiException>()),
      );
      expect(await storage.getToken(), isNull);
    });
  });

  group('AuthApiService.register', () {
    test(
        'mengirim POST /register dengan fallback password_confirmation dan phone opsional',
        () async {
      final capturedBodies = <Map<String, dynamic>>[];
      final capturedPaths = <String>[];

      final client = ApiClient(
        baseUrl: 'https://mola.forloop.my.id/api',
        apiKey: 'test-api-key',
        httpClient: MockClient((request) async {
          capturedPaths.add(request.url.path);
          capturedBodies.add(
            jsonDecode(request.body) as Map<String, dynamic>,
          );
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'token': '16|token-register'},
            }),
            200,
          );
        }),
      );

      final service = AuthApiService(apiClient: client);

      await service.register(
        name: 'Andi Wijaya',
        email: 'andi@example.com',
        password: 'secret123',
        phone: '   ',
      );
      await service.register(
        name: 'Andi Wijaya',
        email: 'andi@example.com',
        password: 'secret123',
        passwordConfirmation: 'secret123',
        phone: '08129998887',
      );

      expect(capturedPaths, ['/api/register', '/api/register']);
      expect(capturedBodies[0], {
        'name': 'Andi Wijaya',
        'email': 'andi@example.com',
        'password': 'secret123',
        'password_confirmation': 'secret123',
      });
      expect(capturedBodies[0].containsKey('phone'), isFalse);
      expect(capturedBodies[1], {
        'name': 'Andi Wijaya',
        'email': 'andi@example.com',
        'password': 'secret123',
        'password_confirmation': 'secret123',
        'phone': '08129998887',
      });
    });
  });
}
