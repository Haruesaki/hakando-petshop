import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/models/category_dto.dart';
import 'package:hakando/data/models/product_dto.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/catalog_api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const baseUrl = 'https://mola.forloop.my.id/api';
  const apiKey = 'moL@-2026';

  CatalogApiService createService(
    Future<http.Response> Function(http.Request request) handler,
  ) {
    final mockClient = MockClient(handler);
    final apiClient = ApiClient(
      httpClient: mockClient,
      baseUrl: baseUrl,
      apiKey: apiKey,
    );
    return CatalogApiService(apiClient: apiClient);
  }

  group('CatalogApiService - Categories', () {
    test('getCategories mem-parsing daftar kategori, paginasi, dan filter slugPrefix dengan mempertahankan pagination asli', () async {
      http.Request? capturedRequest;
      final service = createService((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 1,
                'name': 'Makanan Kucing',
                'slug': 'cat-food-dry',
                'description': 'Nutrisi harian kucing',
                'image': 'categories/cat-food.png',
                'image_url':
                    'https://mola.forloop.my.id/storage/categories/cat-food.png',
                'is_active': 1,
                'created_at': '2026-12-01T08:00:00Z',
                'updated_at': '2026-12-02T09:00:00Z',
              },
              {
                'id': 2,
                'name': 'Makanan Anjing',
                'slug': 'dog-food-wet',
                'image_url':
                    'https://mola.forloop.my.id/storage/categories/dog-food.png',
                'is_active': true,
              },
              {
                'id': 3,
                'name': 'Snack Kucing',
                'slug': 'CAT-TREATS',
                'is_active': false,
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
      });

      final result = await service.getCategories(
        page: 2,
        slugPrefix: 'cat-',
      );

      expect(capturedRequest?.method, 'GET');
      expect(
        capturedRequest?.url.toString(),
        '$baseUrl/categories?page=2',
      );
      expect(capturedRequest?.headers['api-key'], apiKey);
      expect(capturedRequest?.headers.containsKey('Authorization'), isFalse);

      expect(result.items, hasLength(2));
      expect(result.items[0].id, 1);
      expect(result.items[0].name, 'Makanan Kucing');
      expect(result.items[0].slug, 'cat-food-dry');
      expect(result.items[0].description, 'Nutrisi harian kucing');
      expect(result.items[0].image, 'categories/cat-food.png');
      expect(
        result.items[0].imageUrl,
        'https://mola.forloop.my.id/storage/categories/cat-food.png',
      );
      expect(result.items[0].isActive, isTrue);
      expect(result.items[0].createdAt, DateTime.utc(2026, 12, 1, 8, 0, 0));
      expect(result.items[1].id, 3);
      expect(result.items[1].isActive, isFalse);

      expect(result.pagination.currentPage, 2);
      expect(result.pagination.perPage, 10);
      expect(result.pagination.total, 25);
      expect(result.pagination.lastPage, 3);
      expect(result.pagination.hasNextPage, isTrue);
    });

    test('filterBySlugPrefix mengembalikan semua item saat prefix null atau kosong', () {
      final dto = PaginatedCategoriesDto.fromJson({
        'data': [
          {'id': 1, 'name': 'Cat', 'slug': 'cat-food'},
          {'id': 2, 'name': 'Dog', 'slug': 'dog-food'},
        ],
        'pagination': {'current_page': 1, 'per_page': 10, 'total': 2, 'last_page': 1},
      });

      expect(dto.filterBySlugPrefix(null), hasLength(2));
      expect(dto.filterBySlugPrefix('   '), hasLength(2));
    });

    test('getCategoryDetail mengambil detail kategori termasuk products_count', () async {
      http.Request? capturedRequest;
      final service = createService((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 7,
              'name': 'Aksesori Hewan',
              'slug': 'pet-accessories',
              'description': 'Kalung dan mainan',
              'image_url':
                  'https://mola.forloop.my.id/storage/categories/acc.jpg',
              'is_active': '1',
              'products_count': '14',
            },
          }),
          200,
        );
      });

      final category = await service.getCategoryDetail(7);

      expect(capturedRequest?.url.toString(), '$baseUrl/categories/7');
      expect(capturedRequest?.headers['api-key'], apiKey);
      expect(capturedRequest?.headers.containsKey('Authorization'), isFalse);
      expect(category.id, 7);
      expect(category.name, 'Aksesori Hewan');
      expect(category.slug, 'pet-accessories');
      expect(category.productsCount, 14);
      expect(category.isActive, isTrue);
    });
  });

  group('CatalogApiService - Products', () {
    test('getProducts mengirim query params non-null, mem-parsing harga/weight string defensif, dan memfilter prefix opsional', () async {
      http.Request? capturedRequest;
      final service = createService((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 101,
                'category': {
                  'id': 5,
                  'name': 'Gadget Pintar Hewan',
                  'slug': 'smart-feeder-pro',
                },
                'name': 'Mola Smart Feeder WiFi',
                'slug': 'mola-smart-feeder-wifi',
                'sku': 'MOLA-SF-001',
                'description': 'Dispenser pakan otomatis',
                'price': '5499000.00',
                'stock': '12',
                'weight': '0.213',
                'image': 'products/feeder.jpg',
                'image_url':
                    'https://mola.forloop.my.id/storage/products/feeder.jpg',
                'is_active': 1,
                'created_at': '2026-12-01T10:00:00Z',
                'updated_at': '2026-12-03T11:30:00Z',
              },
              {
                'id': 102,
                'category': {
                  'id': 5,
                  'name': 'Gadget Pintar Hewan',
                  'slug': 'smart-feeder-pro',
                },
                'name': 'Kamera Pantau Hewan',
                'slug': 'kamera-pantau-hewan',
                'sku': 'OTHER-CAM-02',
                'price': 5499000,
                'stock': 4,
                'weight': 0.5,
                'is_active': 'true',
              },
              {
                'id': 103,
                'category': {
                  'id': 6,
                  'name': 'Makanan Kucing',
                  'slug': 'cat-food',
                },
                'name': 'Mola Tuna Pouch',
                'slug': 'mola-tuna-pouch',
                'sku': 'MOLA-FOOD-03',
                'price': 25000,
                'stock': 30,
                'is_active': 0,
              },
            ],
            'pagination': {
              'current_page': 1,
              'per_page': 15,
              'total': 3,
              'last_page': 1,
            },
          }),
          200,
        );
      });

      final result = await service.getProducts(
        search: 'feeder',
        categoryId: 5,
        minPrice: 100000,
        maxPrice: 6000000,
        page: 1,
        skuPrefix: 'mola-',
        categorySlugPrefix: 'SMART-',
      );

      expect(capturedRequest?.url.path, '/api/products');
      expect(capturedRequest?.url.queryParameters, {
        'search': 'feeder',
        'category_id': '5',
        'min_price': '100000',
        'max_price': '6000000',
        'page': '1',
      });
      expect(capturedRequest?.headers['api-key'], apiKey);
      expect(capturedRequest?.headers.containsKey('Authorization'), isFalse);

      expect(result.items, hasLength(1));
      final product = result.items.first;
      expect(product.id, 101);
      expect(product.category?.id, 5);
      expect(product.category?.slug, 'smart-feeder-pro');
      expect(product.sku, 'MOLA-SF-001');
      expect(product.price, 5499000.0);
      expect(product.priceInt, 5499000);
      expect(product.stock, 12);
      expect(product.weight, 0.213);
      expect(
        product.imageUrl,
        'https://mola.forloop.my.id/storage/products/feeder.jpg',
      );
      expect(product.isActive, isTrue);
      expect(result.pagination.total, 3);
      expect(result.pagination.perPage, 15);
    });

    test('getProducts mengabaikan query params null dan parsing harga numerik tetap akurat', () async {
      http.Request? capturedRequest;
      final service = createService((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 200,
                'name': 'Pasir Kucing',
                'slug': 'pasir-kucing',
                'sku': 'PK-01',
                'price': 5499000,
                'stock': 8,
              },
            ],
            'pagination': {'current_page': 1, 'per_page': 10, 'total': 1, 'last_page': 1},
          }),
          200,
        );
      });

      final result = await service.getProducts();

      expect(capturedRequest?.url.toString(), '$baseUrl/products');
      expect(result.items.single.price, 5499000.0);
      expect(result.items.single.priceInt, 5499000);
      expect(result.items.single.weight, isNull);
    });

    test('getProductDetail mem-parsing detail produk tunggal dari wrapper data', () async {
      http.Request? capturedRequest;
      final service = createService((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 42,
              'category': {
                'id': 2,
                'name': 'Vitamin',
                'slug': 'vitamin-hewan',
              },
              'name': 'Vitamin Bulu Omega',
              'slug': 'vitamin-bulu-omega',
              'sku': 'VIT-042',
              'description': 'Menjaga kesehatan kulit dan bulu',
              'price': '125500.00',
              'stock': 19,
              'weight': '0.150',
              'image_url':
                  'https://mola.forloop.my.id/storage/products/vit-042.png',
              'is_active': true,
            },
          }),
          200,
        );
      });

      final product = await service.getProductDetail(42);

      expect(capturedRequest?.url.toString(), '$baseUrl/products/42');
      expect(capturedRequest?.headers['api-key'], apiKey);
      expect(product.id, 42);
      expect(product.name, 'Vitamin Bulu Omega');
      expect(product.category?.name, 'Vitamin');
      expect(product.price, 125500.0);
      expect(product.priceInt, 125500);
      expect(product.weight, 0.15);
    });

    test('searchProducts melempar ApiException jika keyword kurang dari 2 karakter setelah trim', () async {
      var requestCount = 0;
      final service = createService((request) async {
        requestCount++;
        return http.Response('{}', 200);
      });

      for (final invalid in ['', ' ', 'a', ' a ']) {
        await expectLater(
          () => service.searchProducts(keyword: invalid),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              'Kata kunci pencarian minimal 2 karakter.',
            ),
          ),
        );
      }

      expect(requestCount, 0);
    });

    test('searchProducts mengirim query params lengkap dan mem-parsing keyword serta filter prefix', () async {
      http.Request? capturedRequest;
      final service = createService((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'keyword': 'whiskas',
            'data': [
              {
                'id': 10,
                'category': {'id': 1, 'name': 'Cat Food', 'slug': 'cat-food'},
                'name': 'Whiskas Tuna 1.2kg',
                'slug': 'whiskas-tuna',
                'sku': 'WHK-01',
                'price': '68000.00',
                'stock': 20,
              },
              {
                'id': 11,
                'category': {'id': 2, 'name': 'Dog Food', 'slug': 'dog-food'},
                'name': 'Whiskas Promo Bundle',
                'slug': 'whiskas-promo',
                'sku': 'OTH-02',
                'price': '95000.00',
                'stock': 5,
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
      });

      final result = await service.searchProducts(
        keyword: '  whiskas  ',
        categoryId: 1,
        minPrice: 50000,
        maxPrice: 100000,
        page: 1,
        skuPrefix: 'whk-',
        categorySlugPrefix: 'cat-',
      );

      expect(capturedRequest?.url.path, '/api/products/search');
      expect(capturedRequest?.url.queryParameters, {
        'keyword': 'whiskas',
        'category_id': '1',
        'min_price': '50000',
        'max_price': '100000',
        'page': '1',
      });
      expect(result.keyword, 'whiskas');
      expect(result.items, hasLength(1));
      expect(result.items.single.id, 10);
      expect(result.pagination.total, 2);
    });

    test('getProductsByCategory mengirim request ke /products/category/{id} dengan query page dan filter skuPrefix', () async {
      http.Request? capturedRequest;
      final service = createService((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'category': {
              'id': 3,
              'name': 'Grooming',
              'slug': 'grooming',
            },
            'data': [
              {
                'id': 301,
                'name': 'Sampo Kucing Antijamur',
                'slug': 'sampo-kucing',
                'sku': 'GRM-01',
                'price': '45000.00',
                'stock': 15,
              },
              {
                'id': 302,
                'name': 'Sisir Bulu Halus',
                'slug': 'sisir-bulu',
                'sku': 'ACC-02',
                'price': '30000.00',
                'stock': 9,
              },
            ],
            'pagination': {
              'current_page': 3,
              'per_page': 10,
              'total': 22,
              'last_page': 3,
            },
          }),
          200,
        );
      });

      final result = await service.getProductsByCategory(
        3,
        page: 3,
        skuPrefix: 'grm',
      );

      expect(
        capturedRequest?.url.toString(),
        '$baseUrl/products/category/3?page=3',
      );
      expect(capturedRequest?.headers['api-key'], apiKey);
      expect(result.category?.id, 3);
      expect(result.category?.slug, 'grooming');
      expect(result.items, hasLength(1));
      expect(result.items.single.sku, 'GRM-01');
      expect(result.pagination.currentPage, 3);
      expect(result.pagination.hasNextPage, isFalse);
    });

    test('PaginatedProductsDto.filterByPrefix hanya menyaring prefix yang tidak kosong', () {
      final dto = PaginatedProductsDto.fromJson({
        'data': [
          {
            'id': 1,
            'category': {'id': 1, 'name': 'Cat', 'slug': 'cat-food'},
            'name': 'Item 1',
            'slug': 'item-1',
            'sku': 'MOLA-01',
            'price': 10000,
          },
          {
            'id': 2,
            'name': 'Item 2 No Category',
            'slug': 'item-2',
            'sku': 'OTHER-02',
            'price': 20000,
          },
        ],
        'pagination': {'current_page': 1, 'per_page': 10, 'total': 2, 'last_page': 1},
      });

      expect(dto.filterByPrefix(), hasLength(2));
      expect(
        dto.filterByPrefix(skuPrefix: '   ', categorySlugPrefix: 'cat-'),
        hasLength(1),
      );
      expect(
        dto.filterByPrefix(categorySlugPrefix: 'cat-').single.id,
        1,
      );
      expect(
        dto.filterByPrefix(skuPrefix: 'other-').single.id,
        2,
      );
    });
  });
}
