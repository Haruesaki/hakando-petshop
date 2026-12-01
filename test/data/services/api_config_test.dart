import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/models/user_profile_dto.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/api_config.dart';

void main() {
  group('ApiConfig', () {
    test('resolveEffectiveStorageBase memakai storageBaseUrl jika tersedia',
        () {
      final result = ApiConfig.resolveEffectiveStorageBase(
        storageBaseUrl: 'https://cdn.hakando.id/storage/',
        apiBaseUrl: 'https://api.hakando.id/api',
      );

      expect(result, 'https://cdn.hakando.id/storage');
    });

    test('resolveEffectiveStorageBase fallback ke <origin>/storage dari apiBaseUrl',
        () {
      final result = ApiConfig.resolveEffectiveStorageBase(
        storageBaseUrl: '',
        apiBaseUrl: 'https://mola.forloop.my.id/api/',
      );

      expect(result, 'https://mola.forloop.my.id/storage');
    });

    test('resolveStorageUrl menangani null, absolute URL, dan path relatif', () {
      expect(
        ApiConfig.resolveStorageUrl(
          null,
          storageBaseOverride: 'https://mola.forloop.my.id/storage',
        ),
        isNull,
      );
      expect(
        ApiConfig.resolveStorageUrl(
          'https://cdn.example.com/foto.png',
          storageBaseOverride: 'https://mola.forloop.my.id/storage',
        ),
        'https://cdn.example.com/foto.png',
      );
      expect(
        ApiConfig.resolveStorageUrl(
          '/avatars/siti.png',
          storageBaseOverride: 'https://mola.forloop.my.id/storage/',
        ),
        'https://mola.forloop.my.id/storage/avatars/siti.png',
      );
      expect(
        ApiConfig.resolveStorageUrl(
          'avatars/bobi.png',
          apiBaseOverride: 'https://staging.hakando.id/api',
        ),
        'https://staging.hakando.id/storage/avatars/bobi.png',
      );
    });

    test('defaultHeaders menyertakan api-key dan Authorization saat ada token',
        () {
      final headers = ApiConfig.defaultHeaders(
        token: 'abc-123',
        apiKeyOverride: 'secret-key',
      );

      expect(headers['Accept'], 'application/json');
      expect(headers['Content-Type'], 'application/json');
      expect(headers['api-key'], 'secret-key');
      expect(headers['Authorization'], 'Bearer abc-123');
    });
  });

  group('ApiClient config validation', () {
    test('melempar ApiException jelas ketika konfigurasi API kosong', () async {
      final client = ApiClient(baseUrl: '', apiKey: '');

      expect(
        () => client.get('/profile'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('UserProfileDto', () {
    test('mempertahankan avatarUrl absolut dari respons JSON', () {
      final dto = UserProfileDto.fromJson({
        'data': {
          'user': {
            'name': 'Siti Rahma',
            'email': 'siti@hakando.id',
            'avatar_url': 'https://mola.forloop.my.id/storage/avatars/siti.jpg',
          },
        },
      });

      expect(dto.name, 'Siti Rahma');
      expect(dto.email, 'siti@hakando.id');
      expect(
        dto.avatarUrl,
        'https://mola.forloop.my.id/storage/avatars/siti.jpg',
      );
    });
  });
}
