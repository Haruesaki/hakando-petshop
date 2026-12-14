import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/repositories/admin_repository.dart';
import 'package:hakando/data/repositories/catalog_repository.dart';
import 'package:hakando/data/repositories/chat_repository.dart';
import 'package:hakando/data/repositories/order_repository.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/auth_session_bus.dart';
import 'package:hakando/data/services/cached_catalog_service.dart';
import 'package:hakando/data/services/cart_api_service.dart';
import 'package:hakando/data/services/cart_sync_service.dart';
import 'package:hakando/data/services/catalog_api_service.dart';
import 'package:hakando/data/services/catalog_cache_store.dart';
import 'package:hakando/data/services/history_api_service.dart';
import 'package:hakando/data/services/notification_api_service.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:hakando/domain/models/admin_models.dart';
import 'package:hakando/domain/models/catalog_models.dart';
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

  ApiClient buildApiClient(
    Future<http.Response> Function(http.Request request) handler,
  ) {
    return ApiClient(
      httpClient: MockClient(handler),
      tokenStorage: tokenStorage,
      sessionBus: sessionBus,
      baseUrl: baseUrl,
      apiKey: apiKey,
    );
  }

  CatalogRepository buildCatalogRepo(
    Future<http.Response> Function(http.Request request) handler, {
    bool enableRemoteApi = true,
  }) {
    final apiClient = buildApiClient(handler);
    final catalogService = CachedCatalogService(
      catalogApiService: CatalogApiService(apiClient: apiClient),
      cacheStore: CatalogCacheStore(),
    );
    final cartSyncService = CartSyncService(
      cartApiService: CartApiService(apiClient: apiClient),
      sessionBus: sessionBus,
    );
    addTearDown(cartSyncService.dispose);
    return CatalogRepository(
      cachedCatalogService: catalogService,
      cartSyncService: cartSyncService,
      tokenStorage: tokenStorage,
      enableRemoteApi: enableRemoteApi,
    );
  }

  AdminRepository buildAdminRepo(
    Future<http.Response> Function(http.Request request) handler, {
    bool enableRemoteApi = true,
  }) {
    final apiClient = buildApiClient(handler);
    return AdminRepository(
      catalogApiService: CatalogApiService(apiClient: apiClient),
      notificationApiService: NotificationApiService(apiClient: apiClient),
      historyApiService: HistoryApiService(apiClient: apiClient),
      enableRemoteApi: enableRemoteApi,
    );
  }

  group('CatalogRepository - Mode Seed Lokal & Sinkronisasi API', () {
    test('mode default (enableRemoteApi: false) menjaga seed 8 kategori, 10 produk, dan 2 item cart', () async {
      var requestCount = 0;
      final repo = buildCatalogRepo(
        (request) async {
          requestCount++;
          return http.Response('{}', 200);
        },
        enableRemoteApi: false,
      );

      expect(repo.getCategories(), hasLength(8));
      expect(repo.getAllProducts(), hasLength(10));
      expect(repo.cartItems, hasLength(2));
      expect(repo.cartCount, 2);

      await repo.hydrateFromApi();
      await repo.loadMoreProducts();
      await repo.syncCartFromApi();
      final localSearch = await repo.searchProductsRemote('Whiskas');

      expect(requestCount, 0);
      expect(repo.getCategories(), hasLength(8));
      expect(repo.getAllProducts(), hasLength(10));
      expect(localSearch.single.id, 'prod-2');

      await repo.addToCartAsync(
        product: repo.getAllProducts().first,
        variant: '4kg',
        quantity: 1,
      );
      expect(repo.cartCount, 3);
      expect(repo.cartItems, hasLength(3));

      await repo.updateCartItemQuantityAsync('prod-1::4kg', 2);
      expect(repo.cartCount, 4);

      await repo.removeCartItemAsync('prod-1::4kg');
      expect(repo.cartCount, 2);
    });

    test('hydrateFromApi, loadMoreProducts, filterProducts, dan searchProductsRemote menyaring kategori kata hewan lintas halaman', () async {
      final requestedPaths = <String>[];
      final repo = buildCatalogRepo((request) async {
        requestedPaths.add('${request.method} ${request.url.path}?${request.url.query}');

        if (request.url.path == '/api/categories') {
          final page = int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
          if (page == 1) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 7,
                    'name': 'Cakes',
                    'slug': 'rte-cakes',
                    'is_active': true,
                  },
                ],
                'pagination': {
                  'current_page': 1,
                  'per_page': 10,
                  'total': 2,
                  'last_page': 2,
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 14,
                  'name': 'Makanan Hewan (Kucing)',
                  'slug': 'makanan-hewan-kucing',
                  'description': 'Kelompok Hakando',
                  'image_url':
                      'https://mola.forloop.my.id/storage/categories/hdk.png',
                  'is_active': true,
                  'products_count': 3,
                },
              ],
              'pagination': {
                'current_page': 2,
                'per_page': 10,
                'total': 2,
                'last_page': 2,
              },
            }),
            200,
          );
        }

        if (request.url.path == '/api/products/category/14') {
          final page = int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
          if (page == 1) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 101,
                    'category': {
                      'id': 14,
                      'name': 'HDK',
                      'slug': 'hdk',
                    },
                    'name': 'Mola Salmon Kibbles 2kg',
                    'slug': 'mola-salmon-kibbles-2kg',
                    'sku': 'HDK-FD-101',
                    'description': 'Pakan premium salmon',
                    'price': '185000.00',
                    'stock': 14,
                    'is_active': true,
                    'image_url':
                        'https://mola.forloop.my.id/storage/products/salmon.jpg',
                  },
                  {
                    'id': 102,
                    'category': {
                      'id': 14,
                      'name': 'HDK',
                      'slug': 'hdk',
                    },
                    'name': 'Pasir Tofu Matcha',
                    'slug': 'pasir-tofu-matcha',
                    'sku': 'HDK-LT-102',
                    'price': 55000,
                    'stock': 0,
                    'is_active': true,
                    'image_url':
                        'https://mola.forloop.my.id/storage/products/matcha.jpg',
                  },
                ],
                'pagination': {
                  'current_page': 1,
                  'per_page': 2,
                  'total': 3,
                  'last_page': 2,
                },
              }),
              200,
            );
          }

          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                // Duplikat id 102 harus diabaikan oleh deduplikasi loadMoreProducts.
                {
                  'id': 102,
                  'category': {
                    'id': 14,
                    'name': 'HDK',
                    'slug': 'hdk',
                  },
                  'name': 'Pasir Tofu Matcha',
                  'slug': 'pasir-tofu-matcha',
                  'sku': 'HDK-LT-102',
                  'price': 55000,
                  'stock': 0,
                  'is_active': true,
                },
                {
                  'id': 103,
                  'category': {
                    'id': 14,
                    'name': 'HDK',
                    'slug': 'hdk',
                  },
                  'name': 'Snack Tuna Creamy',
                  'slug': 'snack-tuna-creamy',
                  'sku': 'HDK-FD-103',
                  'price': 28000,
                  'stock': 20,
                  'is_active': true,
                  'image_url':
                      'https://mola.forloop.my.id/storage/products/snack.jpg',
                },
              ],
              'pagination': {
                'current_page': 2,
                'per_page': 2,
                'total': 3,
                'last_page': 2,
              },
            }),
            200,
          );
        }

        if (request.url.path == '/api/products/search') {
          expect(request.url.queryParameters['keyword'], 'salmon');
          expect(request.url.queryParameters['category_id'], '14');
          return http.Response(
            jsonEncode({
              'success': true,
              'keyword': 'salmon',
              'data': [
                {
                  'id': 101,
                  'category': {
                    'id': 14,
                    'name': 'HDK',
                    'slug': 'hdk',
                  },
                  'name': 'Mola Salmon Kibbles 2kg',
                  'slug': 'mola-salmon-kibbles-2kg',
                  'sku': 'HDK-FD-101',
                  'price': 185000,
                  'stock': 14,
                  'is_active': true,
                  'image_url':
                      'https://mola.forloop.my.id/storage/products/salmon.jpg',
                },
              ],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 1,
                'last_page': 1,
              },
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      final versions = <int>[];
      repo.catalogVersionListenable.addListener(() {
        versions.add(repo.catalogVersionListenable.value);
      });

      await repo.hydrateFromApi();
      expect(repo.isHydratingCatalog, isFalse);
      expect(repo.catalogError, isNull);
      expect(versions, [1]);

      final categories = repo.getCategories();
      expect(categories, hasLength(1));
      expect(categories.single.id, '14');
      expect(categories.single.name, 'Makanan Hewan (Kucing)');
      expect(
        categories.single.imageUrl,
        'https://mola.forloop.my.id/storage/categories/hdk.png',
      );
      expect(repo.getCategoryById('14').name, 'Makanan Hewan (Kucing)');

      expect(repo.getAllProducts(), hasLength(2));
      expect(repo.getAllProducts().first.price, 185000);
      expect(
        repo.getAllProducts().first.imageUrl,
        'https://mola.forloop.my.id/storage/products/salmon.jpg',
      );
      expect(repo.getBestSellerProducts().map((p) => p.id).toList(), ['101']);
      expect(repo.hasMoreRemoteProducts, isTrue);

      await repo.loadMoreProducts();
      expect(repo.isLoadingMoreProducts, isFalse);
      expect(versions, [1, 2]);
      expect(repo.getAllProducts().map((p) => p.id).toList(), ['101', '102', '103']);
      expect(repo.hasMoreRemoteProducts, isFalse);
      expect(
        requestedPaths,
        contains('GET /api/products/category/14?page=2'),
      );

      final filteredCat14 = repo.filterProducts(categoryId: '14');
      expect(filteredCat14.map((p) => p.id).toList(), containsAll(['101', '102', '103']));
      expect(filteredCat14, hasLength(3));

      final searchResults = await repo.searchProductsRemote('  salmon  ');
      expect(searchResults, hasLength(1));
      expect(searchResults.single.id, '101');
      expect(
        requestedPaths.any(
          (entry) =>
              entry.startsWith('GET /api/products/search') &&
              entry.contains('category_id=14'),
        ),
        isTrue,
      );
    });

    test('hydrateFromApi menampilkan daftar kosong bersih saat kategori hewan punya 0 produk di server', () async {
      final repo = buildCatalogRepo((request) async {
        if (request.url.path == '/api/categories') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {'id': 14, 'name': 'Makanan Hewan', 'slug': 'makanan-hewan', 'is_active': true},
                {'id': 13, 'name': 'Hampers', 'slug': 'rte-hampers', 'is_active': true},
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/products/category/14') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 0,
                'last_page': 1,
              },
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      await repo.hydrateFromApi();

      expect(repo.catalogError, isNull);
      expect(repo.getCategories().map((c) => c.id).toList(), ['14']);
      expect(repo.getAllProducts(), isEmpty);
      expect(repo.filterProducts(), isEmpty);
    });

    test('hydrateFromApi menjaga fallback seed lokal dan mengisi catalogError saat request gagal', () async {
      final repo = buildCatalogRepo((request) async {
        return http.Response(
          jsonEncode({'message': 'Server katalog bermasalah'}),
          500,
        );
      });

      await repo.hydrateFromApi();

      expect(repo.catalogError, 'Server katalog bermasalah');
      expect(repo.catalogVersionListenable.value, 0);
      expect(repo.getCategories(), hasLength(8));
      expect(repo.getAllProducts(), hasLength(10));
    });

    test('syncCartFromApi dan mutasi cart async menyinkronkan cartCount serta unavailableCartItems', () async {
      final requests = <String>[];
      final repo = buildCatalogRepo((request) async {
        requests.add('${request.method} ${request.url.path}');

        if (request.method == 'GET' && request.url.path == '/api/cart') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 7,
                'status': 'active',
                'total_items': 3,
                'total_price': 200000,
                'items': [
                  {
                    'id': 501,
                    'quantity': 2,
                    'price': 100000,
                    'subtotal': 200000,
                    'product': {
                      'id': 101,
                      'name': 'Mola Salmon Kibbles',
                      'sku': 'ML-101',
                      'is_active': true,
                      'image_url':
                          'https://mola.forloop.my.id/storage/products/salmon.jpg',
                    },
                  },
                  {
                    'id': 502,
                    'quantity': 1,
                    'price': 50000,
                    'subtotal': 50000,
                    'product': {
                      'id': 102,
                      'name': 'Kalung Nonaktif',
                      'sku': 'ML-102',
                      'is_active': false,
                    },
                  },
                  {
                    'id': 503,
                    'quantity': 0,
                    'price': 35000,
                    'subtotal': 0,
                    'product': {
                      'id': 103,
                      'name': 'Mainan Stok Habis',
                      'sku': 'ML-103',
                      'is_active': true,
                    },
                  },
                ],
              },
            }),
            200,
          );
        }

        if (request.method == 'POST' && request.url.path == '/api/cart/items') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body, {'product_id': 104, 'quantity': 2});
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 7,
                'status': 'active',
                'total_items': 4,
                'total_price': 360000,
                'items': [
                  {
                    'id': 501,
                    'quantity': 2,
                    'price': 100000,
                    'subtotal': 200000,
                    'product': {
                      'id': 101,
                      'name': 'Mola Salmon Kibbles',
                      'sku': 'ML-101',
                      'is_active': true,
                    },
                  },
                  {
                    'id': 504,
                    'quantity': 2,
                    'price': 80000,
                    'subtotal': 160000,
                    'product': {
                      'id': 104,
                      'name': 'Vitamin Bulu',
                      'sku': 'ML-104',
                      'is_active': true,
                    },
                  },
                ],
              },
            }),
            201,
          );
        }

        if (request.method == 'PUT' &&
            request.url.path == '/api/cart/items/504') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body, {'quantity': 4});
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 7,
                'status': 'active',
                'total_items': 6,
                'total_price': 520000,
                'items': [
                  {
                    'id': 501,
                    'quantity': 2,
                    'price': 100000,
                    'subtotal': 200000,
                    'product': {
                      'id': 101,
                      'name': 'Mola Salmon Kibbles',
                      'sku': 'ML-101',
                      'is_active': true,
                    },
                  },
                  {
                    'id': 504,
                    'quantity': 4,
                    'price': 80000,
                    'subtotal': 320000,
                    'product': {
                      'id': 104,
                      'name': 'Vitamin Bulu',
                      'sku': 'ML-104',
                      'is_active': true,
                    },
                  },
                ],
              },
            }),
            200,
          );
        }

        if (request.method == 'DELETE' &&
            request.url.path == '/api/cart/items/504') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 7,
                'status': 'active',
                'total_items': 2,
                'total_price': 200000,
                'items': [
                  {
                    'id': 501,
                    'quantity': 2,
                    'price': 100000,
                    'subtotal': 200000,
                    'product': {
                      'id': 101,
                      'name': 'Mola Salmon Kibbles',
                      'sku': 'ML-101',
                      'is_active': true,
                    },
                  },
                ],
              },
            }),
            200,
          );
        }

        if (request.method == 'DELETE' && request.url.path == '/api/cart') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 7,
                'status': 'active',
                'total_items': 0,
                'total_price': 0,
                'items': [],
              },
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      await repo.syncCartFromApi();
      expect(repo.cartError, isNull);
      expect(repo.cartCount, 3);
      expect(repo.cartItems, hasLength(3));
      expect(repo.hasUnavailableCartItems, isTrue);
      expect(
        repo.unavailableCartItemKeys,
        {'102::Standar', '103::Standar'},
      );
      expect(
        repo.unavailableCartItems.map((e) => e.product.id).toList(),
        ['102', '103'],
      );

      const vitaminProduct = ProductItem(
        id: '104',
        name: 'Vitamin Bulu',
        categoryId: '11',
        categoryLabel: 'Vitamin',
        subCategory: 'Vitamin',
        price: 80000,
        rating: 4.9,
        reviewCount: 0,
        soldCount: 0,
        stock: 10,
        description: 'Vitamin bulu sehat',
      );
      await repo.addToCartAsync(
        product: vitaminProduct,
        variant: '60 Kapsul',
        quantity: 2,
      );
      expect(repo.cartCount, 4);
      expect(repo.hasUnavailableCartItems, isFalse);

      await repo.updateCartItemQuantityAsync('104::60 Kapsul', 4);
      expect(repo.cartCount, 6);

      await repo.removeCartItemAsync('104::60 Kapsul');
      expect(repo.cartCount, 2);
      expect(repo.cartItems.single.product.id, '101');

      await repo.clearCartAsync();
      expect(repo.cartCount, 0);
      expect(repo.cartItems, isEmpty);

      expect(requests, [
        'GET /api/cart',
        'POST /api/cart/items',
        'PUT /api/cart/items/504',
        'DELETE /api/cart/items/504',
        'DELETE /api/cart',
      ]);
    });

    test('syncCartFromApi melewati request jika token kosong dan removeSelectedCartItemsAsync menghapus item tercentang', () async {
      FlutterSecureStorage.setMockInitialValues({});
      var requestCount = 0;
      final repoNoToken = buildCatalogRepo((request) async {
        requestCount++;
        return http.Response('{}', 200);
      });

      await repoNoToken.syncCartFromApi();
      expect(requestCount, 0);
      expect(repoNoToken.cartCount, 2);

      await tokenStorage.saveToken('14|valid');
      final requests = <String>[];
      final repo = buildCatalogRepo((request) async {
        requests.add('${request.method} ${request.url.path}');
        if (request.method == 'GET' && request.url.path == '/api/cart') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 8,
                'status': 'active',
                'total_items': 2,
                'total_price': 150000,
                'items': [
                  {
                    'id': 601,
                    'quantity': 1,
                    'price': 100000,
                    'subtotal': 100000,
                    'product': {
                      'id': 201,
                      'name': 'Item A',
                      'sku': 'SKU-A',
                      'is_active': true,
                    },
                  },
                  {
                    'id': 602,
                    'quantity': 1,
                    'price': 50000,
                    'subtotal': 50000,
                    'product': {
                      'id': 202,
                      'name': 'Item B',
                      'sku': 'SKU-B',
                      'is_active': true,
                    },
                  },
                ],
              },
            }),
            200,
          );
        }

        if (request.method == 'DELETE' &&
            request.url.path == '/api/cart/items/601') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 8,
                'status': 'active',
                'total_items': 1,
                'total_price': 50000,
                'items': [
                  {
                    'id': 602,
                    'quantity': 1,
                    'price': 50000,
                    'subtotal': 50000,
                    'product': {
                      'id': 202,
                      'name': 'Item B',
                      'sku': 'SKU-B',
                      'is_active': true,
                    },
                  },
                ],
              },
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      await repo.syncCartFromApi();
      repo.toggleCartItemSelected('202::Standar');
      await repo.removeSelectedCartItemsAsync();

      expect(requests, ['GET /api/cart', 'DELETE /api/cart/items/601']);
      expect(repo.cartItems.single.product.id, '202');
      expect(repo.cartCount, 1);
    });
  });

  group('AdminRepository - Sinkronisasi & CRUD API', () {
    test('syncFromApi memuat kategori, produk, notifikasi, dan history log dari API', () async {
      final repo = buildAdminRepo((request) async {
        if (request.method == 'GET' && request.url.path == '/api/categories') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 1,
                  'name': 'Makanan Hewan (Kucing)',
                  'slug': 'makanan-hewan-kucing',
                  'description': 'Nutrisi harian',
                  'image_url':
                      'https://mola.forloop.my.id/storage/categories/cat.png',
                  'is_active': true,
                  'products_count': 7,
                },
                {
                  'id': 2,
                  'name': 'Elektronik',
                  'slug': 'elektronik',
                  'is_active': true,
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
        }

        if (request.method == 'GET' &&
            request.url.path == '/api/products/category/1') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 20,
                  'category': {
                    'id': 1,
                    'name': 'HDK',
                    'slug': 'hdk',
                  },
                  'name': 'Royal Canin Hair 2kg',
                  'slug': 'royal-canin-hair-2kg',
                  'sku': 'RC-020',
                  'description': 'Pakan khusus bulu',
                  'price': '245000.00',
                  'stock': 3,
                  'weight': '2.0',
                  'image_url':
                      'https://mola.forloop.my.id/storage/products/rc.png',
                  'is_active': true,
                },
              ],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 1,
                'last_page': 1,
              },
            }),
            200,
          );
        }

        if (request.method == 'GET' &&
            request.url.path == '/api/notifications') {
          return http.Response(
            jsonEncode({
              'success': true,
              'unread_count': 1,
              'data': [
                {
                  'id': 30,
                  'title': 'Stok Menipis',
                  'message': 'Royal Canin tersisa 3 unit',
                  'type': 'stock',
                  'is_read': false,
                  'created_at': DateTime.now()
                      .subtract(const Duration(minutes: 5))
                      .toIso8601String(),
                },
                {
                  'id': 31,
                  'title': 'Pesanan Masuk',
                  'message': 'Order #901 siap dikemas',
                  'type': 'order',
                  'is_read': true,
                  'created_at': DateTime.now()
                      .subtract(const Duration(hours: 2))
                      .toIso8601String(),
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
        }

        if (request.method == 'GET' && request.url.path == '/api/histories') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 40,
                  'activity': 'Update produk',
                  'description': 'Royal Canin Hair 2kg',
                  'created_at': DateTime.now().toIso8601String(),
                },
              ],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 1,
                'last_page': 1,
              },
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      await repo.syncFromApi();

      expect(repo.isSyncing, isFalse);
      expect(repo.lastError, isNull);

      expect(repo.categories, hasLength(1));
      expect(repo.categories.single.id, '1');
      expect(repo.categories.single.slug, 'makanan-hewan-kucing');
      expect(repo.categories.single.extraProductCount, 7);
      expect(
        repo.categories.single.imageUrl,
        'https://mola.forloop.my.id/storage/categories/cat.png',
      );

      expect(repo.products, hasLength(1));
      expect(repo.products.single.id, '20');
      expect(repo.products.single.categoryId, '1');
      expect(repo.products.single.sku, 'RC-020');
      expect(repo.products.single.price, 245000);
      expect(repo.products.single.stock, 3);
      expect(repo.products.single.weightKg, 2.0);
      expect(repo.products.single.slug, 'royal-canin-hair-2kg');
      expect(
        repo.products.single.imageUrl,
        'https://mola.forloop.my.id/storage/products/rc.png',
      );

      expect(repo.notifications, hasLength(2));
      expect(repo.notifications[0].id, '30');
      expect(repo.notifications[0].type, AdminNotificationType.stok);
      expect(repo.notifications[0].isRead, isFalse);
      expect(repo.notifications[1].type, AdminNotificationType.pesanan);
      expect(repo.notifications[1].isRead, isTrue);

      expect(repo.activities, hasLength(1));
      expect(repo.activities.single.id, '40');
      expect(repo.activities.single.summary, 'Update produk • Royal Canin Hair 2kg');
    });

    test('syncFromApi tetap menyelesaikan data publik meski endpoint privat mengembalikan 401', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final repo = buildAdminRepo((request) async {
        if (request.url.path == '/api/categories') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {'id': 5, 'name': 'Vitamin Hewan', 'slug': 'vitamin-hewan', 'is_active': true},
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/products/category/5') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 55,
                  'category': {'id': 5, 'name': 'HDK Vitamin', 'slug': 'hdk-vitamin'},
                  'name': 'Omega Plus',
                  'slug': 'omega-plus',
                  'sku': 'VIT-55',
                  'price': 65000,
                  'stock': 10,
                },
              ],
            }),
            200,
          );
        }
        return http.Response('Unauthorized', 401);
      });

      await repo.syncFromApi();

      expect(repo.categories.single.id, '5');
      expect(repo.products.single.id, '55');
      // Notifikasi dan aktivitas tetap fallback ke seed lokal.
      expect(repo.notifications, hasLength(4));
      expect(repo.activities, hasLength(2));
    });

    test('saveCategoryAsync, deleteCategoryAsync, saveProductAsync, updateProductStockAsync, dan deleteProductAsync memanggil endpoint CRUD dan memperbarui state', () async {
      final recorded = <String>[];
      final repo = buildAdminRepo((request) async {
        recorded.add('${request.method} ${request.url.path}');

        if (request.method == 'POST' && request.url.path == '/api/categories') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['name'], 'Grooming');
          expect(body['slug'], 'grooming');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 9,
                'name': 'Grooming',
                'slug': 'grooming',
                'description': 'Perawatan bulu',
                'is_active': true,
                'products_count': 0,
              },
            }),
            201,
          );
        }

        if (request.method == 'PUT' && request.url.path == '/api/categories/9') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 9,
                'name': 'Grooming Pro',
                'slug': 'grooming-pro',
                'description': 'Perawatan bulu premium',
                'is_active': false,
              },
            }),
            200,
          );
        }

        if (request.method == 'POST' && request.url.path == '/api/products') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['category_id'], 9);
          expect(body['sku'], 'GRM-100');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 88,
                'category': {'id': 9, 'name': 'Grooming Pro', 'slug': 'grooming-pro'},
                'name': 'Sisir Lembut',
                'slug': 'sisir-lembut',
                'sku': 'GRM-100',
                'description': 'Sisir anti rontok',
                'price': 45000,
                'stock': 12,
                'weight': 0.2,
                'is_active': true,
              },
            }),
            201,
          );
        }

        if (request.method == 'PUT' && request.url.path == '/api/products/88') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body.containsKey('name')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 88,
                  'name': 'Sisir Lembut V2',
                  'slug': 'sisir-lembut-v2',
                  'sku': 'GRM-100',
                  'price': 49000,
                  'stock': 15,
                  'is_active': true,
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 88,
                'name': 'Sisir Lembut V2',
                'slug': 'sisir-lembut-v2',
                'sku': 'GRM-100',
                'price': 49000,
                'stock': body['stock'],
                'is_active': body['is_active'],
              },
            }),
            200,
          );
        }

        if (request.method == 'DELETE' && request.url.path == '/api/products/88') {
          return http.Response(jsonEncode({'success': true}), 200);
        }

        if (request.method == 'DELETE' && request.url.path == '/api/categories/9') {
          return http.Response(jsonEncode({'success': true}), 200);
        }

        return http.Response('Not found', 404);
      });

      final createdCatOk = await repo.saveCategoryAsync(
        name: 'Grooming',
        slug: 'grooming',
        description: 'Perawatan bulu',
        isActive: true,
      );
      expect(createdCatOk, isTrue);
      expect(repo.getCategoryById('9')?.name, 'Grooming');

      final updatedCatOk = await repo.saveCategoryAsync(
        id: '9',
        name: 'Grooming Pro',
        slug: 'grooming-pro',
        description: 'Perawatan bulu premium',
        isActive: false,
      );
      expect(updatedCatOk, isTrue);
      expect(repo.getCategoryById('9')?.name, 'Grooming Pro');
      expect(repo.getCategoryById('9')?.isActive, isFalse);

      final createdProdOk = await repo.saveProductAsync(
        name: 'Sisir Lembut',
        categoryId: '9',
        slug: 'sisir-lembut',
        sku: 'GRM-100',
        price: 45000,
        stock: 12,
        weightKg: 0.2,
        description: 'Sisir anti rontok',
        isActive: true,
      );
      expect(createdProdOk, isTrue);
      expect(repo.getProductById('88')?.name, 'Sisir Lembut');

      final updatedProdOk = await repo.saveProductAsync(
        id: '88',
        name: 'Sisir Lembut V2',
        categoryId: '9',
        slug: 'sisir-lembut-v2',
        sku: 'GRM-100',
        price: 49000,
        stock: 15,
        weightKg: 0.2,
        description: 'Sisir anti rontok',
        isActive: true,
      );
      expect(updatedProdOk, isTrue);
      expect(repo.getProductById('88')?.price, 49000);
      expect(repo.getProductById('88')?.categoryId, '9');

      final stockOk = await repo.updateProductStockAsync('88', 25);
      expect(stockOk, isTrue);
      expect(repo.getProductById('88')?.stock, 25);

      final deleteProdOk = await repo.deleteProductAsync('88');
      expect(deleteProdOk, isTrue);
      expect(repo.getProductById('88'), isNull);

      final deleteCatErr = await repo.deleteCategoryAsync('9');
      expect(deleteCatErr, isNull);
      expect(repo.getCategoryById('9'), isNull);

      expect(recorded, [
        'POST /api/categories',
        'PUT /api/categories/9',
        'POST /api/products',
        'PUT /api/products/88',
        'PUT /api/products/88',
        'DELETE /api/products/88',
        'DELETE /api/categories/9',
      ]);
    });

    test('markNotificationReadAsync, markAllNotificationsReadAsync, dan deleteNotificationAsync memperbarui notifikasi dan menangani ApiException ke lastError', () async {
      final recorded = <String>[];
      var failDelete = false;

      final repo = buildAdminRepo((request) async {
        recorded.add('${request.method} ${request.url.path}');

        if (request.method == 'GET' &&
            request.url.path == '/api/notifications') {
          return http.Response(
            jsonEncode({
              'success': true,
              'unread_count': 2,
              'data': [
                {
                  'id': 1,
                  'title': 'Notif Satu',
                  'message': 'Pesan 1',
                  'type': 'stock',
                  'is_read': false,
                },
                {
                  'id': 2,
                  'title': 'Notif Dua',
                  'message': 'Pesan 2',
                  'type': 'order',
                  'is_read': false,
                },
              ],
            }),
            200,
          );
        }
        if (request.method == 'GET' && request.url.path == '/api/categories') {
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        }
        if (request.method == 'GET' && request.url.path == '/api/products') {
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        }
        if (request.method == 'GET' && request.url.path == '/api/histories') {
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        }

        if (request.method == 'PUT' &&
            request.url.path == '/api/notifications/1/read') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 1,
                'title': 'Notif Satu',
                'message': 'Pesan 1',
                'type': 'stock',
                'is_read': true,
              },
            }),
            200,
          );
        }

        if (request.method == 'PUT' &&
            request.url.path == '/api/notifications/read-all') {
          return http.Response(
            jsonEncode({'success': true, 'unread_count': 0}),
            200,
          );
        }

        if (request.method == 'DELETE' &&
            request.url.path == '/api/notifications/2') {
          if (failDelete) {
            return http.Response(
              jsonEncode({'message': 'Gagal menghapus notifikasi'}),
              422,
            );
          }
          return http.Response(jsonEncode({'success': true}), 200);
        }

        return http.Response('Not found', 404);
      });

      await repo.syncFromApi();
      expect(repo.unreadNotificationCount, 2);

      await repo.markNotificationReadAsync('1');
      expect(repo.unreadNotificationCount, 1);
      expect(repo.notifications.first.isRead, isTrue);

      await repo.markAllNotificationsReadAsync();
      expect(repo.unreadNotificationCount, 0);

      await repo.deleteNotificationAsync('2');
      expect(repo.notifications, hasLength(1));

      failDelete = true;
      await repo.deleteNotificationAsync('2');
      expect(repo.lastError, 'Gagal menghapus notifikasi');

      expect(
        recorded.where((entry) => !entry.startsWith('GET ')).toList(),
        [
          'PUT /api/notifications/1/read',
          'PUT /api/notifications/read-all',
          'DELETE /api/notifications/2',
          'DELETE /api/notifications/2',
        ],
      );
    });

    test('operasi CRUD AdminRepository menyimpan pesan ApiException ke lastError saat gagal', () async {
      final repo = buildAdminRepo((request) async {
        if (request.method == 'POST' && request.url.path == '/api/categories') {
          return http.Response(
            jsonEncode({
              'message': 'Validation error',
              'errors': {
                'name': ['Nama kategori sudah digunakan.'],
              },
            }),
            422,
          );
        }
        if (request.method == 'DELETE' && request.url.path == '/api/categories/5') {
          return http.Response(
            jsonEncode({'message': 'Kategori masih memiliki produk aktif.'}),
            409,
          );
        }
        if (request.method == 'POST' && request.url.path == '/api/products') {
          return http.Response(
            jsonEncode({'message': 'SKU produk sudah terdaftar.'}),
            422,
          );
        }
        return http.Response(jsonEncode({'message': 'Akses ditolak'}), 403);
      });

      final catSaveOk = await repo.saveCategoryAsync(
        name: 'Kucing',
        description: 'Duplikat',
        isActive: true,
      );
      expect(catSaveOk, isFalse);
      expect(repo.lastError, 'Nama kategori sudah digunakan.');

      final catDelErr = await repo.deleteCategoryAsync('5');
      expect(catDelErr, 'Kategori masih memiliki produk aktif.');
      expect(repo.lastError, 'Kategori masih memiliki produk aktif.');

      final prodSaveOk = await repo.saveProductAsync(
        name: 'Produk Duplikat',
        categoryId: '1',
        sku: 'DUP-1',
        price: 10000,
        stock: 5,
        weightKg: 0.5,
        description: 'Desc',
        isActive: true,
      );
      expect(prodSaveOk, isFalse);
      expect(repo.lastError, 'SKU produk sudah terdaftar.');

      final prodDelOk = await repo.deleteProductAsync('10');
      expect(prodDelOk, isFalse);
      expect(repo.lastError, 'Akses ditolak');
    });
  });

  group('Mode Kosong Pesanan & Chat pada Live API', () {
    test('AdminRepository, OrderRepository, dan ChatRepository kosong saat enableRemoteApi: true dan aman saat dipakai', () {
      final remoteAdmin = AdminRepository(enableRemoteApi: true);
      expect(remoteAdmin.orders, isEmpty);
      expect(remoteAdmin.chatThreads, isEmpty);

      final localAdmin = AdminRepository(enableRemoteApi: false);
      expect(localAdmin.orders, hasLength(3));
      expect(localAdmin.chatThreads, hasLength(4));

      final remoteOrders = OrderRepository(enableRemoteApi: true);
      expect(remoteOrders.orders, isEmpty);

      final localOrders = OrderRepository(enableRemoteApi: false);
      expect(localOrders.orders, hasLength(3));

      final remoteChats = ChatRepository(enableRemoteApi: true);
      expect(remoteChats.threads, isEmpty);
      final sellerThread = remoteChats.openSellerThread();
      expect(sellerThread.id, 'thread-seller');
      expect(remoteChats.threads, hasLength(1));

      remoteChats.sendMessage(
        threadId: 'thread-seller',
        text: 'Apakah stok ready?',
      );
      expect(remoteChats.getThreadById('thread-seller').messages, isNotEmpty);

      final localChats = ChatRepository(enableRemoteApi: false);
      expect(localChats.threads, hasLength(4));
    });
  });
}
