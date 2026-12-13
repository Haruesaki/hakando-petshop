import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/models/user_profile_dto.dart';
import 'package:hakando/data/repositories/profile_repository.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/profile_api_service.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:hakando/domain/models/user_profile.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeProfileApiService extends ProfileApiService {
  _FakeProfileApiService({this.uploadResponse});

  final JsonMap? uploadResponse;

  JsonMap? lastUpdatePayload;
  List<int>? lastUploadFileBytes;
  String? lastUploadFilename;
  int deleteCalls = 0;

  @override
  Future<JsonMap> updateProfile(JsonMap payload) async {
    lastUpdatePayload = payload;
    return {
      'success': true,
      'data': {
        'user': {
          'name': payload['name'] ?? 'Budi Santoso',
          'email': payload['email'] ?? 'budi@example.com',
        },
        'profile': {
          'full_name': payload['full_name'] ?? 'Budi Santoso',
          'phone': payload['phone'] ?? '08123456789',
          'gender': payload['gender'],
          'birth_date': payload['birth_date'],
          'address': payload['address'] ?? 'Jl. Melati No. 1',
          'city': payload['city'] ?? 'Bandar Lampung',
          'province': payload['province'] ?? 'Lampung',
          'postal_code': payload['postal_code'],
          'avatar_url': 'https://mola.forloop.my.id/storage/avatars/budi.jpg',
        },
      },
    };
  }

  @override
  Future<JsonMap> uploadAvatar({
    String? filePath,
    List<int>? fileBytes,
    String? filename,
  }) async {
    if ((fileBytes == null || fileBytes.isEmpty) &&
        (filePath == null || filePath.trim().isEmpty)) {
      throw const ApiException('Berkas avatar wajib dipilih.');
    }

    lastUploadFileBytes = fileBytes;
    lastUploadFilename = filename;

    return uploadResponse ??
        {
          'success': true,
          'data': {
            'avatar_url':
                'https://mola.forloop.my.id/storage/avatars/baru.jpg',
          },
        };
  }

  @override
  Future<JsonMap> deleteAvatar() async {
    deleteCalls++;
    return {'success': true};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('UserProfileDto', () {
    test('mem-parsing gender, birthDate, dan postalCode serta kompatibel dengan toDomain',
        () {
      final dto = UserProfileDto.fromJson({
        'data': {
          'user': {
            'name': 'Siti Rahma',
            'email': 'siti@hakando.id',
          },
          'profile': {
            'full_name': 'Siti Rahma Putri',
            'phone': '08120001112',
            'gender': 'female',
            'birth_date': '1998-05-12',
            'address': 'Jl. Kartini No. 10',
            'city': 'Bandar Lampung',
            'province': 'Lampung',
            'postal_code': '35111',
            'avatar_url': 'https://mola.forloop.my.id/storage/avatars/siti.jpg',
          },
        },
      });

      expect(dto.name, 'Siti Rahma Putri');
      expect(dto.email, 'siti@hakando.id');
      expect(dto.phone, '08120001112');
      expect(dto.gender, 'female');
      expect(dto.birthDate, '1998-05-12');
      expect(dto.postalCode, '35111');

      final pets = [
        const PetItem(id: 'p1', name: 'Mochi', breed: 'Persia'),
      ];
      final domain = dto.toDomain(existingPets: pets);
      expect(domain.name, 'Siti Rahma Putri');
      expect(domain.pets, pets);
      expect(domain.city, 'Bandar Lampung');
      expect(domain.role, 'customer');
      expect(domain.membershipLabel, 'Sahabat Hakando');
      expect(domain.isAdmin, isFalse);
    });

    test('mem-parsing role admin, is_admin, dan membershipLabel Admin Toko', () {
      final dto = UserProfileDto.fromJson({
        'data': {
          'user': {
            'name': 'Admin Hakando',
            'email': 'owner@hakando.id',
            'role': 'admin',
          },
          'profile': {
            'full_name': 'Admin Toko',
            'postal_code': '35141',
          },
        },
      });

      expect(dto.role, 'admin');
      expect(dto.postalCode, '35141');
      final domain = dto.toDomain(existingPets: const []);
      expect(domain.role, 'admin');
      expect(domain.isAdmin, isTrue);
      expect(domain.membershipLabel, 'Admin Toko');

      final fallbackAdmin = UserProfileDto.fromJson({
        'data': {
          'user': {
            'name': 'Owner',
            'email': 'admin@hakando.id',
          },
        },
      });
      expect(fallbackAdmin.role, 'admin');
      expect(fallbackAdmin.toDomain(existingPets: const []).isAdmin, isTrue);
    });
  });

  group('ProfileApiService', () {
    test('uploadAvatar melempar ApiException saat fileBytes dan filePath kosong',
        () async {
      final storage = TokenStorageService();
      await storage.saveSession(token: 'token-123', rememberMe: true);

      final service = ProfileApiService(
        apiClient: ApiClient(
          baseUrl: 'https://mola.forloop.my.id/api',
          apiKey: 'test-api-key',
          tokenStorage: storage,
          httpClient: MockClient(
            (_) async => http.Response('{}', 200),
          ),
        ),
      );

      await expectLater(
        service.uploadAvatar(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Berkas avatar wajib dipilih.',
          ),
        ),
      );
      await expectLater(
        service.uploadAvatar(filePath: '   '),
        throwsA(isA<ApiException>()),
      );
    });

    test('uploadAvatar mengirim multipart POST /profile/avatar dan deleteAvatar mengirim DELETE',
        () async {
      final storage = TokenStorageService();
      await storage.saveSession(token: 'token-123', rememberMe: true);

      String? capturedUploadMethod;
      String? capturedUploadPath;
      String? capturedDeleteMethod;
      String? capturedDeletePath;
      String? capturedAuthHeader;

      final service = ProfileApiService(
        apiClient: ApiClient(
          baseUrl: 'https://mola.forloop.my.id/api',
          apiKey: 'test-api-key',
          tokenStorage: storage,
          httpClient: MockClient((request) async {
            if (request.method == 'POST') {
              capturedUploadMethod = request.method;
              capturedUploadPath = request.url.path;
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': {
                    'avatar_url':
                        'https://mola.forloop.my.id/storage/avatars/test.jpg',
                  },
                }),
                200,
              );
            }
            capturedDeleteMethod = request.method;
            capturedDeletePath = request.url.path;
            capturedAuthHeader = request.headers['Authorization'];
            return http.Response(jsonEncode({'success': true}), 200);
          }),
        ),
      );

      final uploadJson = await service.uploadAvatar(fileBytes: [1, 2, 3, 4]);
      expect(capturedUploadMethod, 'POST');
      expect(capturedUploadPath, '/api/profile/avatar');
      expect(
        (uploadJson['data'] as Map<String, dynamic>)['avatar_url'],
        'https://mola.forloop.my.id/storage/avatars/test.jpg',
      );

      await service.deleteAvatar();
      expect(capturedDeleteMethod, 'DELETE');
      expect(capturedDeletePath, '/api/profile/avatar');
      expect(capturedAuthHeader, 'Bearer token-123');
    });
  });

  group('ProfileRepository', () {
    test('updateProfile hanya mengirim field non-null, menyimpan cache, dan mempertahankan existingPets',
        () async {
      final storage = TokenStorageService();
      final fakeApi = _FakeProfileApiService();
      final repo = ProfileRepository(
        profileApiService: fakeApi,
        tokenStorage: storage,
      );
      final pets = [const PetItem(id: '1', name: 'Kiko', breed: 'Shiba')];

      final updated = await repo.updateProfile(
        fullName: 'Budi Pembaruan',
        gender: 'male',
        birthDate: '1995-01-20',
        postalCode: '35142',
        existingPets: pets,
      );

      expect(fakeApi.lastUpdatePayload, {
        'full_name': 'Budi Pembaruan',
        'gender': 'male',
        'birth_date': '1995-01-20',
        'postal_code': '35142',
      });
      expect(updated.name, 'Budi Pembaruan');
      expect(updated.pets, pets);

      final cached = await repo.getCachedProfile();
      expect(cached?.name, 'Budi Pembaruan');
      expect(cached?.pets.length, 1);
      expect(cached?.pets.first.name, 'Kiko');
    });

    test('uploadAvatar me-resolve URL avatar dan memperbarui avatarUrl di cache',
        () async {
      final storage = TokenStorageService();
      await storage.saveCachedProfile(
        const UserProfile(
          name: 'Budi Santoso',
          email: 'budi@example.com',
          membershipLabel: 'Sahabat Hakando',
          pets: [PetItem(id: '1', name: 'Mochi', breed: 'Persia')],
          avatarUrl: 'https://mola.forloop.my.id/storage/avatars/lama.jpg',
        ),
      );

      final fakeApi = _FakeProfileApiService(
        uploadResponse: {
          'success': true,
          'data': {
            'avatar': 'https://mola.forloop.my.id/storage/avatars/baru.png',
          },
        },
      );
      final repo = ProfileRepository(
        profileApiService: fakeApi,
        tokenStorage: storage,
      );

      final url = await repo.uploadAvatar(
        fileBytes: [10, 20, 30],
        filename: 'baru.png',
      );

      expect(url, 'https://mola.forloop.my.id/storage/avatars/baru.png');
      expect(fakeApi.lastUploadFileBytes, [10, 20, 30]);
      expect(fakeApi.lastUploadFilename, 'baru.png');

      final cached = await repo.getCachedProfile();
      expect(
        cached?.avatarUrl,
        'https://mola.forloop.my.id/storage/avatars/baru.png',
      );
      expect(cached?.name, 'Budi Santoso');
      expect(cached?.pets.first.name, 'Mochi');
    });

    test('uploadAvatar melempar ApiException saat berkas avatar kosong',
        () async {
      final storage = TokenStorageService();
      final repo = ProfileRepository(
        profileApiService: _FakeProfileApiService(),
        tokenStorage: storage,
      );

      await expectLater(
        repo.uploadAvatar(),
        throwsA(isA<ApiException>()),
      );
    });

    test('deleteAvatar menghapus avatarUrl menjadi null di cache sambil menjaga data profil lain',
        () async {
      final storage = TokenStorageService();
      await storage.saveCachedProfile(
        const UserProfile(
          name: 'Budi Santoso',
          email: 'budi@example.com',
          role: 'admin',
          membershipLabel: 'Admin Toko',
          pets: [PetItem(id: '1', name: 'Mochi', breed: 'Persia')],
          phone: '08123456789',
          avatarUrl: 'https://mola.forloop.my.id/storage/avatars/lama.jpg',
          address: 'Jl. Melati No. 1',
          city: 'Bandar Lampung',
          province: 'Lampung',
          hasUnreadNotification: false,
        ),
      );

      final fakeApi = _FakeProfileApiService();
      final repo = ProfileRepository(
        profileApiService: fakeApi,
        tokenStorage: storage,
      );

      await repo.deleteAvatar();

      expect(fakeApi.deleteCalls, 1);

      final cached = await repo.getCachedProfile();
      expect(cached, isNotNull);
      expect(cached!.avatarUrl, isNull);
      expect(cached.role, 'admin');
      expect(cached.isAdmin, isTrue);
      expect(cached.membershipLabel, 'Admin Toko');
      expect(cached.name, 'Budi Santoso');
      expect(cached.email, 'budi@example.com');
      expect(cached.phone, '08123456789');
      expect(cached.address, 'Jl. Melati No. 1');
      expect(cached.city, 'Bandar Lampung');
      expect(cached.province, 'Lampung');
      expect(cached.hasUnreadNotification, isFalse);
      expect(cached.pets.single.name, 'Mochi');
    });
  });
}
