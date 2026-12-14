import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/cart_api_service.dart';
import 'package:hakando/data/services/history_api_service.dart';
import 'package:hakando/data/services/notification_api_service.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const baseUrl = 'https://mola.forloop.my.id/api';
  const apiKey = 'test-api-key';
  const expectedAuthHeader = 'Bearer 14|valid';

  ApiClient buildClient(
    Future<http.Response> Function(http.Request request) handler,
  ) {
    return ApiClient(
      httpClient: MockClient(handler),
      tokenStorage: TokenStorageService(),
      baseUrl: baseUrl,
      apiKey: apiKey,
    );
  }

  Map<String, dynamic> sampleCartPayload({
    int totalItems = 3,
    dynamic totalPrice = '11298000.00',
    List<Map<String, dynamic>>? items,
  }) {
    return {
      'success': true,
      'data': {
        'id': 7,
        'status': 'active',
        'total_items': totalItems,
        'total_price': totalPrice,
        'items': items ??
            [
              {
                'id': 101,
                'quantity': 2,
                'price': '5499000.00',
                'subtotal': 10998000,
                'product': {
                  'id': 50,
                  'name': 'Mola Smart Feeder Pro',
                  'sku': 'ML-FDR-01',
                  'image_url':
                      'https://mola.forloop.my.id/storage/products/feeder.jpg',
                },
              },
              {
                'id': 102,
                'quantity': 1,
                'price': 300000,
                'subtotal': '300000.40',
                'product': {
                  'id': 51,
                  'name': 'Kalung Anti Hilang',
                  'sku': 'ML-CLR-02',
                  'image': 'https://mola.forloop.my.id/storage/products/collar.png',
                  'is_active': 0,
                },
              },
            ],
      },
    };
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'hakando_auth_token': '14|valid',
    });
  });

  group('CartApiService & CartDto', () {
    test(
      'getCart mengirim Authorization header dan mem-parsing price string vs subtotal int',
      () async {
        late http.Request captured;
        final service = CartApiService(
          apiClient: buildClient((request) async {
            captured = request;
            return http.Response(jsonEncode(sampleCartPayload()), 200);
          }),
        );

        final cart = await service.getCart();

        expect(captured.method, 'GET');
        expect(captured.url.path, '/api/cart');
        expect(captured.headers['Authorization'], expectedAuthHeader);
        expect(captured.headers['api-key'], apiKey);

        expect(cart.id, 7);
        expect(cart.status, 'active');
        expect(cart.totalItems, 3);
        expect(cart.totalPrice, 11298000.0);
        expect(cart.totalPriceInt, 11298000);
        expect(cart.items.length, 2);

        final first = cart.items[0];
        expect(first.id, 101);
        expect(first.quantity, 2);
        expect(first.price, 5499000.0);
        expect(first.priceInt, 5499000);
        expect(first.subtotal, 10998000.0);
        expect(first.subtotalInt, 10998000);
        expect(first.product.id, 50);
        expect(first.product.name, 'Mola Smart Feeder Pro');
        expect(first.product.sku, 'ML-FDR-01');
        expect(
          first.product.imageUrl,
          'https://mola.forloop.my.id/storage/products/feeder.jpg',
        );
        expect(first.product.isActive, isTrue);

        final second = cart.items[1];
        expect(second.price, 300000.0);
        expect(second.subtotal, 300000.4);
        expect(second.subtotalInt, 300000);
        expect(second.product.isActive, isFalse);
      },
    );

    test(
      'addItem mengirim POST /cart/items dan menolak quantity < 1 tanpa request HTTP',
      () async {
        var callCount = 0;
        late http.Request captured;
        final service = CartApiService(
          apiClient: buildClient((request) async {
            callCount++;
            captured = request;
            return http.Response(jsonEncode(sampleCartPayload()), 201);
          }),
        );

        await expectLater(
          service.addItem(productId: 50, quantity: 0),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              'Jumlah produk minimal 1.',
            ),
          ),
        );
        await expectLater(
          service.addItem(productId: 50, quantity: -3),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              'Jumlah produk minimal 1.',
            ),
          ),
        );
        expect(callCount, 0);

        final cart = await service.addItem(productId: 50, quantity: 2);
        expect(callCount, 1);
        expect(captured.method, 'POST');
        expect(captured.url.path, '/api/cart/items');
        expect(captured.headers['Authorization'], expectedAuthHeader);
        expect(jsonDecode(captured.body), {'product_id': 50, 'quantity': 2});
        expect(cart.items.first.quantity, 2);
      },
    );

    test(
      'updateItemQuantity mengirim PUT /cart/items/{id} dan menolak quantity < 1',
      () async {
        var callCount = 0;
        late http.Request captured;
        final service = CartApiService(
          apiClient: buildClient((request) async {
            callCount++;
            captured = request;
            return http.Response(
              jsonEncode(sampleCartPayload(totalItems: 4)),
              200,
            );
          }),
        );

        await expectLater(
          service.updateItemQuantity(itemId: 101, quantity: 0),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              'Jumlah produk minimal 1.',
            ),
          ),
        );
        expect(callCount, 0);

        final cart = await service.updateItemQuantity(itemId: 101, quantity: 4);
        expect(callCount, 1);
        expect(captured.method, 'PUT');
        expect(captured.url.path, '/api/cart/items/101');
        expect(captured.headers['Authorization'], expectedAuthHeader);
        expect(jsonDecode(captured.body), {'quantity': 4});
        expect(cart.totalItems, 4);
      },
    );

    test(
      'removeItem dan clearCart memanggil endpoint DELETE dengan Authorization',
      () async {
        final requests = <http.Request>[];
        final service = CartApiService(
          apiClient: buildClient((request) async {
            requests.add(request);
            return http.Response(
              jsonEncode(
                sampleCartPayload(
                  totalItems: 0,
                  totalPrice: 0,
                  items: const [],
                ),
              ),
              200,
            );
          }),
        );

        final afterRemove = await service.removeItem(101);
        final afterClear = await service.clearCart();

        expect(requests.length, 2);
        expect(requests[0].method, 'DELETE');
        expect(requests[0].url.path, '/api/cart/items/101');
        expect(requests[0].headers['Authorization'], expectedAuthHeader);

        expect(requests[1].method, 'DELETE');
        expect(requests[1].url.path, '/api/cart');
        expect(requests[1].headers['Authorization'], expectedAuthHeader);

        expect(afterRemove.items, isEmpty);
        expect(afterClear.totalItems, 0);
        expect(afterClear.totalPriceInt, 0);
      },
    );

    test('melempar ApiException 401 bila token tidak ada di storage', () async {
      FlutterSecureStorage.setMockInitialValues({});
      var callCount = 0;
      final service = CartApiService(
        apiClient: buildClient((request) async {
          callCount++;
          return http.Response('{}', 200);
        }),
      );

      await expectLater(
        service.getCart(),
        throwsA(
          isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue),
        ),
      );
      expect(callCount, 0);
    });
  });

  group('HistoryApiService & HistoryDto', () {
    test(
      'getHistories mengirim query filter non-null dan mem-parsing daftar berpaginasi',
      () async {
        final capturedRequests = <http.Request>[];
        final service = HistoryApiService(
          apiClient: buildClient((request) async {
            capturedRequests.add(request);
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 11,
                    'activity': 'checkout',
                    'description': 'Pembelian Mola Smart Feeder Pro',
                    'metadata': {'order_id': 'ORD-99', 'amount': 5499000},
                    'receipt': 'INV-2026-0099',
                    'created_at': '2026-12-10T14:30:00Z',
                  },
                ],
                'pagination': {
                  'current_page': 2,
                  'per_page': 10,
                  'total': 25,
                  'last_page': 3,
                },
              }),
              200,
            );
          }),
        );

        final filtered = await service.getHistories(
          activity: 'checkout',
          dateFrom: '2026-12-01',
          dateTo: '2026-12-13',
          page: 2,
        );
        await service.getHistories();

        expect(capturedRequests.length, 2);
        final firstReq = capturedRequests[0];
        expect(firstReq.method, 'GET');
        expect(firstReq.url.path, '/api/histories');
        expect(firstReq.headers['Authorization'], expectedAuthHeader);
        expect(firstReq.url.queryParameters, {
          'activity': 'checkout',
          'date_from': '2026-12-01',
          'date_to': '2026-12-13',
          'page': '2',
        });

        final secondReq = capturedRequests[1];
        expect(secondReq.url.hasQuery, isFalse);

        expect(filtered.items.length, 1);
        final item = filtered.items.first;
        expect(item.id, 11);
        expect(item.activity, 'checkout');
        expect(item.description, 'Pembelian Mola Smart Feeder Pro');
        expect(item.metadata, {'order_id': 'ORD-99', 'amount': 5499000});
        expect(item.receipt, 'INV-2026-0099');
        expect(item.createdAt, DateTime.utc(2026, 12, 10, 14, 30, 0));

        expect(filtered.pagination.currentPage, 2);
        expect(filtered.pagination.perPage, 10);
        expect(filtered.pagination.total, 25);
        expect(filtered.pagination.lastPage, 3);
        expect(filtered.pagination.hasNextPage, isTrue);
      },
    );

    test(
      'getHistoryDetail memanggil GET /histories/{id} dan menangani metadata non-map secara defensif',
      () async {
        late http.Request captured;
        final service = HistoryApiService(
          apiClient: buildClient((request) async {
            captured = request;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 42,
                  'activity': 'login',
                  'description': 'Login berhasil dari perangkat Android',
                  'metadata': [],
                  'receipt': null,
                  'created_at': '2026-12-12T08:00:00Z',
                },
              }),
              200,
            );
          }),
        );

        final detail = await service.getHistoryDetail(42);

        expect(captured.method, 'GET');
        expect(captured.url.path, '/api/histories/42');
        expect(captured.headers['Authorization'], expectedAuthHeader);
        expect(detail.id, 42);
        expect(detail.activity, 'login');
        expect(detail.metadata, isNull);
        expect(detail.receipt, isNull);
        expect(detail.createdAt, DateTime.utc(2026, 12, 12, 8, 0, 0));
      },
    );
  });

  group('NotificationApiService & NotificationDto', () {
    test(
      'getNotifications mengirim query is_read dan page serta mem-parsing unread_count',
      () async {
        final requests = <http.Request>[];
        final service = NotificationApiService(
          apiClient: buildClient((request) async {
            requests.add(request);
            return http.Response(
              jsonEncode({
                'success': true,
                'unread_count': 3,
                'data': [
                  {
                    'id': 1,
                    'title': 'Pesanan Dikirim',
                    'message': 'Paket Anda sedang dalam perjalanan.',
                    'type': 'order',
                    'is_read': false,
                    'read_at': null,
                    'created_at': '2026-12-13T10:00:00Z',
                  },
                  {
                    'id': 2,
                    'title': 'Promo Spesial',
                    'message': 'Diskon 20% makanan kucing.',
                    'type': 'promo',
                    'is_read': 1,
                    'read_at': '2026-12-13T11:00:00Z',
                    'created_at': '2026-12-12T09:00:00Z',
                  },
                ],
                'pagination': {
                  'current_page': 1,
                  'per_page': 10,
                  'total': 2,
                  'last_page': 1,
                },
              }),
              200,
            );
          }),
        );

        final result = await service.getNotifications(isRead: false, page: 1);
        await service.getNotifications();

        expect(requests.length, 2);
        expect(requests[0].method, 'GET');
        expect(requests[0].url.path, '/api/notifications');
        expect(requests[0].headers['Authorization'], expectedAuthHeader);
        expect(requests[0].url.queryParameters, {
          'is_read': 'false',
          'page': '1',
        });
        expect(requests[1].url.hasQuery, isFalse);

        expect(result.unreadCount, 3);
        expect(result.items.length, 2);
        expect(result.items[0].id, 1);
        expect(result.items[0].title, 'Pesanan Dikirim');
        expect(result.items[0].isRead, isFalse);
        expect(result.items[0].readAt, isNull);
        expect(result.items[1].isRead, isTrue);
        expect(result.items[1].readAt, DateTime.utc(2026, 12, 13, 11, 0, 0));
        expect(result.pagination.hasNextPage, isFalse);
      },
    );

    test(
      'getNotificationDetail dan markAsRead memanggil endpoint yang sesuai',
      () async {
        final requests = <http.Request>[];
        final service = NotificationApiService(
          apiClient: buildClient((request) async {
            requests.add(request);
            final isMarkRead = request.method == 'PUT';
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 9,
                  'title': 'Pengingat Vaksin',
                  'message': 'Jadwal vaksin Mochi besok pukul 10:00.',
                  'type': 'reminder',
                  'is_read': isMarkRead,
                  'read_at': isMarkRead ? '2026-12-13T12:00:00Z' : null,
                  'created_at': '2026-12-13T07:00:00Z',
                },
              }),
              200,
            );
          }),
        );

        final detail = await service.getNotificationDetail(9);
        final marked = await service.markAsRead(9);

        expect(requests.length, 2);
        expect(requests[0].method, 'GET');
        expect(requests[0].url.path, '/api/notifications/9');
        expect(requests[0].headers['Authorization'], expectedAuthHeader);
        expect(detail.isRead, isFalse);

        expect(requests[1].method, 'PUT');
        expect(requests[1].url.path, '/api/notifications/9/read');
        expect(requests[1].headers['Authorization'], expectedAuthHeader);
        expect(marked.isRead, isTrue);
        expect(marked.readAt, DateTime.utc(2026, 12, 13, 12, 0, 0));
      },
    );

    test(
      'markAllAsRead memanggil PUT /notifications/read-all dan mengembalikan unread_count',
      () async {
        late http.Request captured;
        final service = NotificationApiService(
          apiClient: buildClient((request) async {
            captured = request;
            return http.Response(
              jsonEncode({
                'success': true,
                'unread_count': 0,
              }),
              200,
            );
          }),
        );

        final unreadCount = await service.markAllAsRead();

        expect(captured.method, 'PUT');
        expect(captured.url.path, '/api/notifications/read-all');
        expect(captured.headers['Authorization'], expectedAuthHeader);
        expect(unreadCount, 0);
      },
    );

    test(
      'deleteNotification dan deleteAllNotifications memanggil endpoint DELETE dengan Authorization',
      () async {
        final requests = <http.Request>[];
        final service = NotificationApiService(
          apiClient: buildClient((request) async {
            requests.add(request);
            return http.Response(
              jsonEncode({'success': true}),
              200,
            );
          }),
        );

        await service.deleteNotification(9);
        await service.deleteAllNotifications();

        expect(requests.length, 2);
        expect(requests[0].method, 'DELETE');
        expect(requests[0].url.path, '/api/notifications/9');
        expect(requests[0].headers['Authorization'], expectedAuthHeader);

        expect(requests[1].method, 'DELETE');
        expect(requests[1].url.path, '/api/notifications');
        expect(requests[1].headers['Authorization'], expectedAuthHeader);
      },
    );
  });
}
