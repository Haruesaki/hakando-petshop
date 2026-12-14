import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/auth_session_bus.dart';
import 'package:hakando/data/services/cart_api_service.dart';
import 'package:hakando/data/services/cart_sync_service.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const baseUrl = 'https://mola.forloop.my.id/api';
  const apiKey = 'test-api-key';

  late AuthSessionBus sessionBus;
  late TokenStorageService tokenStorage;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'hakando_auth_token': '14|valid',
    });
    tokenStorage = TokenStorageService();
    sessionBus = AuthSessionBus(
      nowProvider: () => DateTime.utc(2026, 12, 13, 18, 0, 0),
    );
  });

  tearDown(() async {
    await sessionBus.dispose();
  });

  CartSyncService buildSyncService(
    Future<http.Response> Function(http.Request request) handler,
  ) {
    final apiClient = ApiClient(
      httpClient: MockClient(handler),
      tokenStorage: tokenStorage,
      sessionBus: sessionBus,
      baseUrl: baseUrl,
      apiKey: apiKey,
    );
    return CartSyncService(
      cartApiService: CartApiService(apiClient: apiClient),
      sessionBus: sessionBus,
    );
  }

  Map<String, dynamic> cartPayload({
    required int totalItems,
    required dynamic totalPrice,
    required List<Map<String, dynamic>> items,
  }) {
    return {
      'success': true,
      'data': {
        'id': 7,
        'status': 'active',
        'total_items': totalItems,
        'total_price': totalPrice,
        'items': items,
      },
    };
  }

  Map<String, dynamic> cartItemJson({
    required int id,
    required int productId,
    required String name,
    required int quantity,
    double price = 150000,
    bool isActive = true,
  }) {
    return {
      'id': id,
      'quantity': quantity,
      'price': price,
      'subtotal': price * quantity,
      'product': {
        'id': productId,
        'name': name,
        'sku': 'SKU-$productId',
        'is_active': isActive,
      },
    };
  }

  group('CartSyncService', () {
    test(
      'syncCart memperbarui cart, badgeCountNotifier, status isSyncing, dan mendeteksi unavailableItems',
      () async {
        final completer = Completer<http.Response>();
        final service = buildSyncService((request) {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/cart');
          expect(request.headers['Authorization'], 'Bearer 14|valid');
          return completer.future;
        });
        addTearDown(service.dispose);

        final badgeUpdates = <int>[];
        service.badgeCountNotifier.addListener(() {
          badgeUpdates.add(service.badgeCountNotifier.value);
        });

        final future = service.syncCart();
        expect(service.isSyncing, isTrue);

        completer.complete(
          http.Response(
            jsonEncode(
              cartPayload(
                totalItems: 4,
                totalPrice: 600000,
                items: [
                  cartItemJson(
                    id: 101,
                    productId: 50,
                    name: 'Mola Feeder',
                    quantity: 2,
                    isActive: true,
                  ),
                  cartItemJson(
                    id: 102,
                    productId: 51,
                    name: 'Kalung Nonaktif',
                    quantity: 2,
                    isActive: false,
                  ),
                  cartItemJson(
                    id: 103,
                    productId: 52,
                    name: 'Snack Stok Nol',
                    quantity: 0,
                    isActive: true,
                  ),
                ],
              ),
            ),
            200,
          ),
        );

        final result = await future;
        expect(result, isNotNull);
        expect(service.isSyncing, isFalse);
        expect(service.lastError, isNull);
        expect(service.cart, isNotNull);
        expect(service.items.length, 3);
        expect(service.badgeCount, 4);
        expect(service.badgeCountNotifier.value, 4);
        expect(badgeUpdates, [4]);

        expect(service.hasUnavailableItems, isTrue);
        expect(service.unavailableItems.map((e) => e.id).toList(), [102, 103]);
      },
    );

    test(
      'addItem, updateItemQuantity, removeItem, dan clearCart menyinkronkan badge dan daftar item dari server',
      () async {
        final recordedRequests = <String>[];
        final service = buildSyncService((request) async {
          recordedRequests.add('${request.method} ${request.url.path}');

          if (request.method == 'POST' && request.url.path == '/api/cart/items') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body, {'product_id': 50, 'quantity': 2});
            return http.Response(
              jsonEncode(
                cartPayload(
                  totalItems: 2,
                  totalPrice: 300000,
                  items: [
                    cartItemJson(
                      id: 101,
                      productId: 50,
                      name: 'Mola Feeder',
                      quantity: 2,
                    ),
                  ],
                ),
              ),
              201,
            );
          }

          if (request.method == 'PUT' &&
              request.url.path == '/api/cart/items/101') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body, {'quantity': 5});
            return http.Response(
              jsonEncode(
                cartPayload(
                  totalItems: 5,
                  totalPrice: 750000,
                  items: [
                    cartItemJson(
                      id: 101,
                      productId: 50,
                      name: 'Mola Feeder',
                      quantity: 5,
                    ),
                  ],
                ),
              ),
              200,
            );
          }

          if (request.method == 'DELETE' &&
              request.url.path == '/api/cart/items/101') {
            return http.Response(
              jsonEncode(
                cartPayload(
                  totalItems: 1,
                  totalPrice: 100000,
                  items: [
                    cartItemJson(
                      id: 104,
                      productId: 53,
                      name: 'Mainan Kucing',
                      quantity: 1,
                      price: 100000,
                    ),
                  ],
                ),
              ),
              200,
            );
          }

          if (request.method == 'DELETE' && request.url.path == '/api/cart') {
            return http.Response(
              jsonEncode(
                cartPayload(
                  totalItems: 0,
                  totalPrice: 0,
                  items: const [],
                ),
              ),
              200,
            );
          }

          return http.Response('Not found', 404);
        });
        addTearDown(service.dispose);

        final afterAdd = await service.addItem(productId: 50, quantity: 2);
        expect(afterAdd?.totalItems, 2);
        expect(service.badgeCount, 2);
        expect(service.items.single.quantity, 2);
        expect(service.hasUnavailableItems, isFalse);

        final afterUpdate =
            await service.updateItemQuantity(itemId: 101, quantity: 5);
        expect(afterUpdate?.totalItems, 5);
        expect(service.badgeCount, 5);
        expect(service.items.single.quantity, 5);

        final afterRemove = await service.removeItem(101);
        expect(afterRemove?.totalItems, 1);
        expect(service.badgeCount, 1);
        expect(service.items.single.id, 104);

        final afterClear = await service.clearCart();
        expect(afterClear?.totalItems, 0);
        expect(service.badgeCount, 0);
        expect(service.items, isEmpty);

        expect(recordedRequests, [
          'POST /api/cart/items',
          'PUT /api/cart/items/101',
          'DELETE /api/cart/items/101',
          'DELETE /api/cart',
        ]);
      },
    );

    test(
      'error non-401 mengisi lastError sambil mempertahankan cart dan badgeCount sebelumnya',
      () async {
        var callCount = 0;
        final service = buildSyncService((request) async {
          callCount++;
          if (callCount == 1) {
            return http.Response(
              jsonEncode(
                cartPayload(
                  totalItems: 3,
                  totalPrice: 450000,
                  items: [
                    cartItemJson(
                      id: 101,
                      productId: 50,
                      name: 'Mola Feeder',
                      quantity: 3,
                    ),
                  ],
                ),
              ),
              200,
            );
          }

          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Stok produk tidak mencukupi.',
            }),
            422,
          );
        });
        addTearDown(service.dispose);

        await service.syncCart();
        expect(service.badgeCount, 3);
        expect(service.items.length, 1);

        final failedResult =
            await service.updateItemQuantity(itemId: 101, quantity: 99);

        expect(failedResult, isNull);
        expect(service.isSyncing, isFalse);
        expect(service.lastError, 'Stok produk tidak mencukupi.');
        expect(service.cart, isNotNull);
        expect(service.badgeCount, 3);
        expect(service.badgeCountNotifier.value, 3);
        expect(service.items.single.quantity, 3);
      },
    );

    test(
      'respons HTTP 401 lewat ApiClient mereset state keranjang lokal dan menyimpan lastError',
      () async {
        var callCount = 0;
        final service = buildSyncService((request) async {
          callCount++;
          if (callCount == 1) {
            return http.Response(
              jsonEncode(
                cartPayload(
                  totalItems: 2,
                  totalPrice: 300000,
                  items: [
                    cartItemJson(
                      id: 102,
                      productId: 51,
                      name: 'Kalung Nonaktif',
                      quantity: 2,
                      isActive: false,
                    ),
                  ],
                ),
              ),
              200,
            );
          }

          return http.Response(
            jsonEncode({
              'message': 'Unauthenticated.',
            }),
            401,
          );
        });
        addTearDown(service.dispose);

        await service.syncCart();
        expect(service.cart, isNotNull);
        expect(service.badgeCount, 2);
        expect(service.hasUnavailableItems, isTrue);

        final result = await service.syncCart();
        await Future<void>.delayed(Duration.zero);

        expect(result, isNull);
        expect(service.cart, isNull);
        expect(service.items, isEmpty);
        expect(service.badgeCount, 0);
        expect(service.badgeCountNotifier.value, 0);
        expect(service.unavailableItems, isEmpty);
        expect(service.hasUnavailableItems, isFalse);
        expect(service.isSyncing, isFalse);
        expect(service.lastError, 'Unauthenticated.');
      },
    );

    test(
      'AuthSessionBus.notifySessionExpired langsung otomatis mereset state keranjang lokal',
      () async {
        final service = buildSyncService((request) async {
          return http.Response(
            jsonEncode(
              cartPayload(
                totalItems: 2,
                totalPrice: 300000,
                items: [
                  cartItemJson(
                    id: 102,
                    productId: 51,
                    name: 'Kalung Nonaktif',
                    quantity: 2,
                    isActive: false,
                  ),
                ],
              ),
            ),
            200,
          );
        });
        addTearDown(service.dispose);

        await service.syncCart();
        expect(service.cart, isNotNull);
        expect(service.badgeCount, 2);
        expect(service.unavailableItems.length, 1);

        sessionBus.notifySessionExpired('Sesi berakhir oleh logout.');
        await Future<void>.delayed(Duration.zero);

        expect(service.cart, isNull);
        expect(service.items, isEmpty);
        expect(service.badgeCount, 0);
        expect(service.badgeCountNotifier.value, 0);
        expect(service.unavailableItems, isEmpty);
        expect(service.hasUnavailableItems, isFalse);
        expect(service.lastError, isNull);
        expect(service.isSyncing, isFalse);
      },
    );

    test(
      'dispose membatalkan langganan AuthSessionBus dan menjaga operasi lanjutan tetap aman',
      () async {
        final service = buildSyncService((request) async {
          return http.Response(
            jsonEncode(
              cartPayload(
                totalItems: 1,
                totalPrice: 150000,
                items: [
                  cartItemJson(
                    id: 101,
                    productId: 50,
                    name: 'Mola Feeder',
                    quantity: 1,
                  ),
                ],
              ),
            ),
            200,
          );
        });

        await service.syncCart();
        service.dispose();

        sessionBus.notifySessionExpired('Sesi berakhir.');
        await Future<void>.delayed(Duration.zero);

        expect(await service.syncCart(), isNull);
      },
    );
  });
}
