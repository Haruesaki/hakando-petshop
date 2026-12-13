import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const baseUrl = 'https://api.hakando.test/api';
  const apiKey = 'test-api-key-123';

  late TokenStorageService tokenStorage;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    tokenStorage = TokenStorageService();
  });

  ApiClient buildClient(http.Client mockClient) {
    return ApiClient(
      httpClient: mockClient,
      tokenStorage: tokenStorage,
      baseUrl: baseUrl,
      apiKey: apiKey,
    );
  }

  group('ApiClient.get', () {
    test(
      'menggabungkan queryParameters dengan query existing, mengabaikan null, dan mengirim header Accept serta api-key',
      () async {
        late http.Request capturedRequest;

        final client = buildClient(
          MockClient((request) async {
            capturedRequest = request;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'items': []},
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

        final response = await client.get(
          '/products?category=dog&page=1',
          queryParameters: {
            'page': 2,
            'limit': 15,
            'search': null,
            'in_stock': true,
          },
        );

        expect(capturedRequest.method, 'GET');
        expect(capturedRequest.url.path, '/api/products');
        expect(capturedRequest.url.queryParameters, {
          'category': 'dog',
          'page': '2',
          'limit': '15',
          'in_stock': 'true',
        });
        expect(capturedRequest.url.queryParameters.containsKey('search'), isFalse);
        expect(capturedRequest.headers['Accept'], 'application/json');
        expect(capturedRequest.headers['api-key'], apiKey);
        expect(capturedRequest.headers.containsKey('Authorization'), isFalse);
        expect(response['success'], isTrue);
      },
    );

    test(
      'mengembalikan map kosong untuk body kosong dan membungkus JSON non-map ke key data',
      () async {
        var callCount = 0;
        final client = buildClient(
          MockClient((request) async {
            callCount++;
            if (callCount == 1) {
              return http.Response('   ', 204);
            }
            return http.Response(jsonEncode(['a', 'b']), 200);
          }),
        );

        expect(await client.get('/empty'), isEmpty);
        expect(await client.get('/list'), {'data': ['a', 'b']});
      },
    );
  });

  group('ApiClient HTTP write methods (post, put, delete)', () {
    test(
      'post mengirim metode POST, JSON body ter-encode, dan Bearer token saat requiresAuth=true',
      () async {
        await tokenStorage.saveToken('sanctum-post-token');
        late http.Request capturedRequest;

        final client = buildClient(
          MockClient((request) async {
            capturedRequest = request;
            return http.Response(
              jsonEncode({'success': true, 'id': 10}),
              201,
            );
          }),
        );

        final payload = {'name': 'Mochi', 'age': 2};
        final result = await client.post(
          '/pets',
          body: payload,
          queryParameters: {'source': 'mobile', 'ignored': null},
          requiresAuth: true,
        );

        expect(capturedRequest.method, 'POST');
        expect(capturedRequest.url.path, '/api/pets');
        expect(capturedRequest.url.queryParameters, {'source': 'mobile'});
        expect(jsonDecode(capturedRequest.body), payload);
        expect(capturedRequest.headers['Accept'], 'application/json');
        expect(capturedRequest.headers['Content-Type'], 'application/json');
        expect(capturedRequest.headers['api-key'], apiKey);
        expect(
          capturedRequest.headers['Authorization'],
          'Bearer sanctum-post-token',
        );
        expect(result['id'], 10);
      },
    );

    test(
      'put mengirim metode PUT, JSON body ter-encode, dan Bearer token saat requiresAuth=true',
      () async {
        await tokenStorage.saveToken('sanctum-put-token');
        late http.Request capturedRequest;

        final client = buildClient(
          MockClient((request) async {
            capturedRequest = request;
            return http.Response(jsonEncode({'updated': true}), 200);
          }),
        );

        final payload = {'full_name': 'Siti Rahma', 'city': 'Jakarta'};
        final result = await client.put(
          '/profile',
          body: payload,
          requiresAuth: true,
        );

        expect(capturedRequest.method, 'PUT');
        expect(capturedRequest.url.path, '/api/profile');
        expect(jsonDecode(capturedRequest.body), payload);
        expect(capturedRequest.headers['Content-Type'], 'application/json');
        expect(
          capturedRequest.headers['Authorization'],
          'Bearer sanctum-put-token',
        );
        expect(result['updated'], isTrue);
      },
    );

    test(
      'delete mengirim metode DELETE, JSON body ter-encode, dan Bearer token saat requiresAuth=true',
      () async {
        await tokenStorage.saveToken('sanctum-delete-token');
        late http.Request capturedRequest;

        final client = buildClient(
          MockClient((request) async {
            capturedRequest = request;
            return http.Response(jsonEncode({'deleted': true}), 200);
          }),
        );

        final payload = {'reason': 'duplicate'};
        final result = await client.delete(
          '/pets/9',
          body: payload,
          requiresAuth: true,
        );

        expect(capturedRequest.method, 'DELETE');
        expect(capturedRequest.url.path, '/api/pets/9');
        expect(jsonDecode(capturedRequest.body), payload);
        expect(capturedRequest.headers['Content-Type'], 'application/json');
        expect(
          capturedRequest.headers['Authorization'],
          'Bearer sanctum-delete-token',
        );
        expect(result['deleted'], isTrue);
      },
    );
  });

  group('ApiClient auth guard', () {
    test(
      'melempar ApiException statusCode 401 (isUnauthorized=true) tanpa memanggil jaringan saat token null',
      () async {
        var networkCalled = false;
        final client = buildClient(
          MockClient((request) async {
            networkCalled = true;
            return http.Response('{}', 200);
          }),
        );

        await expectLater(
          client.get('/profile', requiresAuth: true),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
                .having((e) => e.isNetworkError, 'isNetworkError', isFalse),
          ),
        );
        expect(networkCalled, isFalse);
      },
    );

    test(
      'melempar ApiException statusCode 401 (isUnauthorized=true) tanpa memanggil jaringan saat token string kosong',
      () async {
        await tokenStorage.saveToken('');
        var networkCalled = false;

        final client = buildClient(
          MockClient((request) async {
            networkCalled = true;
            return http.Response('{}', 200);
          }),
        );

        await expectLater(
          client.post('/orders', body: {'qty': 1}, requiresAuth: true),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
                .having((e) => e.isNetworkError, 'isNetworkError', isFalse),
          ),
        );
        expect(networkCalled, isFalse);
      },
    );
  });

  group('ApiClient.postMultipart', () {
    test(
      'menggunakan POST MultipartRequest dengan fields, fileBytes, api-key, Bearer token, dan Content-Type multipart/form-data',
      () async {
        await tokenStorage.saveToken('sanctum-upload-token');

        late http.BaseRequest capturedRequest;
        late String capturedRawBody;

        final client = buildClient(
          MockClient.streaming((request, bodyStream) async {
            capturedRequest = request;
            capturedRawBody = utf8.decode(await bodyStream.toBytes());
            final responseBytes = utf8.encode(
              jsonEncode({'success': true, 'avatar': 'mochi.png'}),
            );
            return http.StreamedResponse(
              http.ByteStream.fromBytes(responseBytes),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

        final fileBytes = utf8.encode('fake-png-binary-content');
        final result = await client.postMultipart(
          '/profile/avatar',
          fields: const {'name': 'Mochi', 'species': 'cat'},
          queryParameters: {'overwrite': true, 'unused': null},
          fileField: 'avatar',
          fileBytes: fileBytes,
          filename: 'mochi.png',
          requiresAuth: true,
        );

        expect(capturedRequest, isA<http.MultipartRequest>());
        final multipart = capturedRequest as http.MultipartRequest;

        expect(multipart.method, 'POST');
        expect(multipart.url.path, '/api/profile/avatar');
        expect(multipart.url.queryParameters, {'overwrite': 'true'});
        expect(multipart.fields, {'name': 'Mochi', 'species': 'cat'});
        expect(multipart.files, hasLength(1));
        expect(multipart.files.first.field, 'avatar');
        expect(multipart.files.first.filename, 'mochi.png');
        expect(multipart.files.first.length, fileBytes.length);

        expect(multipart.headers['Accept'], 'application/json');
        expect(multipart.headers['api-key'], apiKey);
        expect(
          multipart.headers['Authorization'],
          'Bearer sanctum-upload-token',
        );
        expect(
          multipart.headers['Content-Type'],
          startsWith('multipart/form-data; boundary='),
        );
        expect(
          multipart.headers['Content-Type'],
          isNot(contains('application/json')),
        );

        expect(capturedRawBody, contains('name="name"'));
        expect(capturedRawBody, contains('Mochi'));
        expect(capturedRawBody, contains('filename="mochi.png"'));
        expect(capturedRawBody, contains('fake-png-binary-content'));
        expect(result['avatar'], 'mochi.png');
      },
    );

    test(
      'menggunakan nama file default upload.bin saat filename tidak diberikan dan tanpa Authorization saat requiresAuth=false',
      () async {
        late http.MultipartRequest capturedMultipart;

        final client = buildClient(
          MockClient.streaming((request, bodyStream) async {
            capturedMultipart = request as http.MultipartRequest;
            await bodyStream.drain<void>();
            return http.StreamedResponse(
              http.ByteStream.fromBytes(utf8.encode(jsonEncode({'ok': true}))),
              200,
            );
          }),
        );

        await client.postMultipart(
          '/public/feedback',
          fields: const {'note': 'Bagus'},
          fileField: 'attachment',
          fileBytes: const [1, 2, 3, 4],
        );

        expect(capturedMultipart.files.first.filename, 'upload.bin');
        expect(capturedMultipart.headers.containsKey('Authorization'), isFalse);
        expect(capturedMultipart.headers['api-key'], apiKey);
      },
    );
  });

  group('ApiClient error handling', () {
    test(
      'mengekstrak pesan error pertama dari Laravel errors map pada status 422',
      () async {
        final client = buildClient(
          MockClient((request) async {
            return http.Response(
              jsonEncode({
                'message': 'The given data was invalid.',
                'errors': {
                  'email': [
                    'Email sudah terdaftar.',
                    'Format email tidak valid.',
                  ],
                  'password': ['Kata sandi minimal 8 karakter.'],
                },
              }),
              422,
            );
          }),
        );

        await expectLater(
          client.post('/register', body: {'email': 'taken@example.com'}),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having((e) => e.message, 'message', 'Email sudah terdaftar.')
                .having((e) => e.isUnauthorized, 'isUnauthorized', isFalse)
                .having((e) => e.isNetworkError, 'isNetworkError', isFalse),
          ),
        );
      },
    );

    test(
      'mengekstrak nilai string langsung pada errors map saat value bukan List',
      () async {
        final client = buildClient(
          MockClient((request) async {
            return http.Response(
              jsonEncode({
                'errors': {'token': 'Token verifikasi tidak valid.'},
              }),
              422,
            );
          }),
        );

        await expectLater(
          client.post('/verify'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having(
                  (e) => e.message,
                  'message',
                  'Token verifikasi tidak valid.',
                ),
          ),
        );
      },
    );

    test(
      'mengekstrak field message pada error server 500',
      () async {
        final client = buildClient(
          MockClient((request) async {
            return http.Response(
              jsonEncode({'message': 'Terjadi gangguan pada server.'}),
              500,
            );
          }),
        );

        await expectLater(
          client.get('/dashboard'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 500)
                .having(
                  (e) => e.message,
                  'message',
                  'Terjadi gangguan pada server.',
                )
                .having((e) => e.isNetworkError, 'isNetworkError', isFalse),
          ),
        );
      },
    );

    test(
      'menyediakan pesan fallback untuk 401 dan status server lain ketika body tanpa message',
      () async {
        var callCount = 0;
        final client = buildClient(
          MockClient((request) async {
            callCount++;
            return http.Response('{}', callCount == 1 ? 401 : 503);
          }),
        );

        await expectLater(
          client.get('/me'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
                .having(
                  (e) => e.message,
                  'message',
                  'Email atau kata sandi salah, atau sesi telah berakhir.',
                ),
          ),
        );

        await expectLater(
          client.get('/health'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 503)
                .having(
                  (e) => e.message,
                  'message',
                  'Permintaan gagal dengan kode status 503.',
                ),
          ),
        );
      },
    );

    test(
      'membungkus SocketException menjadi ApiException dengan isNetworkError=true',
      () async {
        final client = buildClient(
          MockClient((request) async {
            throw const SocketException('Failed host lookup');
          }),
        );

        await expectLater(
          client.get('/pets'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.isNetworkError, 'isNetworkError', isTrue)
                .having((e) => e.statusCode, 'statusCode', isNull)
                .having(
                  (e) => e.message,
                  'message',
                  'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
                ),
          ),
        );
      },
    );

    test(
      'membungkus TimeoutException menjadi ApiException dengan isNetworkError=true',
      () async {
        final client = buildClient(
          MockClient((request) async {
            throw TimeoutException('Connection timed out');
          }),
        );

        await expectLater(
          client.get('/pets'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.isNetworkError, 'isNetworkError', isTrue)
                .having((e) => e.statusCode, 'statusCode', isNull)
                .having(
                  (e) => e.message,
                  'message',
                  'Waktu koneksi habis. Silakan coba beberapa saat lagi.',
                ),
          ),
        );
      },
    );

    test(
      'membungkus http.ClientException menjadi ApiException dengan isNetworkError=true',
      () async {
        final client = buildClient(
          MockClient((request) async {
            throw http.ClientException('Connection closed before full header');
          }),
        );

        await expectLater(
          client.get('/pets'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.isNetworkError, 'isNetworkError', isTrue)
                .having((e) => e.statusCode, 'statusCode', isNull)
                .having(
                  (e) => e.message,
                  'message',
                  'Koneksi ke server terputus. Periksa jaringan Anda.',
                ),
          ),
        );
      },
    );
  });
}
