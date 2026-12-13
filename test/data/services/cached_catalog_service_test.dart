import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/catalog_api_service.dart';
import 'package:hakando/data/services/catalog_cache_store.dart';
import 'package:hakando/data/services/cached_catalog_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _TestHarness {
  _TestHarness({
    Duration ttl = const Duration(minutes: 5),
    DateTime? initialNow,
    http.Response Function(http.Request request, int callNumber)? responseBuilder,
  }) : currentNow = initialNow ?? DateTime.utc(2026, 12, 13, 12, 0, 0) {
    final mockClient = MockClient((request) async {
      requestCount++;
      capturedRequests.add(request);
      if (responseBuilder != null) {
        return responseBuilder(request, requestCount);
      }
      return _defaultResponse(request, requestCount);
    });

    final apiClient = ApiClient(
      httpClient: mockClient,
      baseUrl: baseUrl,
      apiKey: apiKey,
    );
    cacheStore = CatalogCacheStore(
      ttl: ttl,
      nowProvider: () => currentNow,
    );
    service = CachedCatalogService(
      catalogApiService: CatalogApiService(apiClient: apiClient),
      cacheStore: cacheStore,
    );
  }

  static const baseUrl = 'https://mola.forloop.my.id/api';
  static const apiKey = 'moL@-2026';

  DateTime currentNow;
  int requestCount = 0;
  final List<http.Request> capturedRequests = <http.Request>[];
  late final CatalogCacheStore cacheStore;
  late final CachedCatalogService service;

  void advance(Duration duration) {
    currentNow = currentNow.add(duration);
  }

  static http.Response _defaultResponse(http.Request request, int callNumber) {
    final path = request.url.path;
    final query = request.url.queryParameters;

    if (path.endsWith('/categories')) {
      final page = int.tryParse(query['page'] ?? '1') ?? 1;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': page * 10 + 1,
              'name': 'Kategori $page-A (call $callNumber)',
              'slug': 'cat-food-$page',
              'is_active': true,
            },
            {
              'id': page * 10 + 2,
              'name': 'Kategori $page-B (call $callNumber)',
              'slug': 'dog-food-$page',
              'is_active': true,
            },
          ],
          'pagination': {
            'current_page': page,
            'per_page': 10,
            'total': 20,
            'last_page': 2,
          },
        }),
        200,
      );
    }

    if (path.contains('/categories/')) {
      final id = int.tryParse(path.split('/').last) ?? 1;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'id': id,
            'name': 'Detail Kategori $id (call $callNumber)',
            'slug': 'kategori-$id',
            'products_count': 5 + callNumber,
          },
        }),
        200,
      );
    }

    if (path.endsWith('/products/search')) {
      final keyword = query['keyword'] ?? '';
      return http.Response(
        jsonEncode({
          'success': true,
          'keyword': keyword,
          'data': [
            {
              'id': 900 + callNumber,
              'name': 'Hasil $keyword #$callNumber',
              'slug': 'hasil-$callNumber',
              'sku': 'SRCH-$callNumber',
              'price': 15000 + callNumber,
            },
          ],
          'pagination': {
            'current_page': int.tryParse(query['page'] ?? '1') ?? 1,
            'per_page': 10,
            'total': 1,
            'last_page': 1,
          },
        }),
        200,
      );
    }

    if (path.contains('/products/category/')) {
      final categoryId = int.tryParse(path.split('/').last) ?? 1;
      final page = int.tryParse(query['page'] ?? '1') ?? 1;
      return http.Response(
        jsonEncode({
          'success': true,
          'category': {
            'id': categoryId,
            'name': 'Kategori $categoryId',
            'slug': 'cat-$categoryId',
          },
          'data': [
            {
              'id': categoryId * 100 + page,
              'name': 'Produk Kat $categoryId Hal $page (call $callNumber)',
              'slug': 'prod-$categoryId-$page',
              'sku': 'CAT$categoryId-001',
              'price': 25000,
            },
            {
              'id': categoryId * 100 + page + 50,
              'name': 'Produk Lain $categoryId (call $callNumber)',
              'slug': 'other-$categoryId-$page',
              'sku': 'OTH$categoryId-002',
              'price': 30000,
            },
          ],
          'pagination': {
            'current_page': page,
            'per_page': 10,
            'total': 2,
            'last_page': 1,
          },
        }),
        200,
      );
    }

    if (path.endsWith('/products')) {
      final page = int.tryParse(query['page'] ?? '1') ?? 1;
      final categoryId = query['category_id'] ?? 'all';
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': page * 100 + 1,
              'category': {
                'id': int.tryParse(categoryId) ?? 1,
                'name': 'Cat $categoryId',
                'slug': 'cat-$categoryId',
              },
              'name': 'Produk $categoryId p$page (call $callNumber)',
              'slug': 'produk-$categoryId-$page',
              'sku': 'SKU-A-$page',
              'price': 50000,
            },
            {
              'id': page * 100 + 2,
              'category': {
                'id': int.tryParse(categoryId) ?? 2,
                'name': 'Dog $categoryId',
                'slug': 'dog-$categoryId',
              },
              'name': 'Produk B $categoryId p$page (call $callNumber)',
              'slug': 'produk-b-$categoryId-$page',
              'sku': 'SKU-B-$page',
              'price': 75000,
            },
          ],
          'pagination': {
            'current_page': page,
            'per_page': 10,
            'total': 20,
            'last_page': 2,
          },
        }),
        200,
      );
    }

    if (path.contains('/products/')) {
      final id = int.tryParse(path.split('/').last) ?? 1;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'id': id,
            'name': 'Detail Produk $id (call $callNumber)',
            'slug': 'detail-produk-$id',
            'sku': 'DETAIL-$id',
            'price': 99000 + callNumber,
            'stock': 12,
          },
        }),
        200,
      );
    }

    return http.Response(jsonEncode({'message': 'Not found'}), 404);
  }
}

void main() {
  group('CachedCatalogService - Cache Hit dalam TTL', () {
    test(
      'getCategories, getCategoryDetail, getProducts, getProductDetail, dan getProductsByCategory memakai cache pada panggilan ke-2',
      () async {
        final harness = _TestHarness();

        final cat1 = await harness.service.getCategories(page: 1);
        final cat2 = await harness.service.getCategories(page: 1);
        expect(harness.requestCount, 1);
        expect(cat2.items.first.name, cat1.items.first.name);

        final catDetail1 = await harness.service.getCategoryDetail(7);
        final catDetail2 = await harness.service.getCategoryDetail(7);
        expect(harness.requestCount, 2);
        expect(catDetail2.name, catDetail1.name);

        final prod1 = await harness.service.getProducts(categoryId: 3, page: 1);
        final prod2 = await harness.service.getProducts(categoryId: 3, page: 1);
        expect(harness.requestCount, 3);
        expect(prod2.items.first.name, prod1.items.first.name);

        final prodDetail1 = await harness.service.getProductDetail(42);
        final prodDetail2 = await harness.service.getProductDetail(42);
        expect(harness.requestCount, 4);
        expect(prodDetail2.name, prodDetail1.name);

        final byCat1 = await harness.service.getProductsByCategory(3, page: 1);
        final byCat2 = await harness.service.getProductsByCategory(3, page: 1);
        expect(harness.requestCount, 5);
        expect(byCat2.items.first.name, byCat1.items.first.name);

        expect(harness.cacheStore.activeEntryCount, 5);
      },
    );
  });

  group('CachedCatalogService - Isolasi Cache Key Parameter', () {
    test(
      'parameter halaman, kategori, filter harga, dan prefix berbeda menggunakan key terpisah',
      () async {
        final harness = _TestHarness();

        final catPage1 = await harness.service.getCategories(page: 1);
        final catPage2 = await harness.service.getCategories(page: 2);
        final catPrefix = await harness.service.getCategories(
          page: 1,
          slugPrefix: 'cat-',
        );
        expect(harness.requestCount, 3);
        expect(catPage1.pagination.currentPage, 1);
        expect(catPage2.pagination.currentPage, 2);
        expect(catPrefix.items, hasLength(1));

        // Panggilan ulang dengan kombinasi persis sama harus hit cache.
        await harness.service.getCategories(page: 1);
        await harness.service.getCategories(page: 2);
        await harness.service.getCategories(page: 1, slugPrefix: 'CAT-');
        expect(harness.requestCount, 3);

        final prodCat1 = await harness.service.getProducts(
          categoryId: 1,
          minPrice: 10000,
          maxPrice: 90000,
          page: 1,
          skuPrefix: 'SKU-A',
        );
        final prodCat2 = await harness.service.getProducts(
          categoryId: 2,
          minPrice: 10000,
          maxPrice: 90000,
          page: 1,
          skuPrefix: 'SKU-A',
        );
        final prodSearch = await harness.service.getProducts(
          search: 'wet',
          categoryId: 1,
          minPrice: 10000,
          maxPrice: 90000,
          page: 1,
          skuPrefix: 'SKU-A',
        );
        final byCat1 = await harness.service.getProductsByCategory(
          1,
          page: 1,
          skuPrefix: 'CAT1',
        );
        final byCat2 = await harness.service.getProductsByCategory(
          2,
          page: 1,
          skuPrefix: 'CAT2',
        );

        expect(harness.requestCount, 8);
        expect(prodCat1.items.first.category?.id, 1);
        expect(prodCat2.items.first.category?.id, 2);
        expect(prodSearch.items, hasLength(1));
        expect(byCat1.category?.id, 1);
        expect(byCat2.category?.id, 2);

        // Pastikan getProducts dan getProductsByCategory tidak saling menimpa.
        final prodCat1Again = await harness.service.getProducts(
          categoryId: 1,
          minPrice: 10000,
          maxPrice: 90000,
          page: 1,
          skuPrefix: 'SKU-A',
        );
        final byCat1Again = await harness.service.getProductsByCategory(
          1,
          page: 1,
          skuPrefix: 'CAT1',
        );
        expect(harness.requestCount, 8);
        expect(prodCat1Again.items.first.name, prodCat1.items.first.name);
        expect(byCat1Again.items.first.name, byCat1.items.first.name);
      },
    );
  });

  group('CachedCatalogService - Kedaluwarsa TTL', () {
    test(
      'menggunakan cache sebelum 5 menit dan mengambil ulang dari server setelah melewati TTL 5 menit',
      () async {
        final harness = _TestHarness();

        final initialCategories = await harness.service.getCategories(page: 1);
        final initialProduct = await harness.service.getProductDetail(10);
        expect(harness.requestCount, 2);

        // Tepat sebelum batas TTL (4 menit 59 detik) -> masih valid.
        harness.advance(const Duration(minutes: 4, seconds: 59));
        final cachedCategories = await harness.service.getCategories(page: 1);
        final cachedProduct = await harness.service.getProductDetail(10);
        expect(harness.requestCount, 2);
        expect(
          cachedCategories.items.first.name,
          initialCategories.items.first.name,
        );
        expect(cachedProduct.name, initialProduct.name);

        // Melewati batas TTL (>= 5 menit) -> wajib fetch ulang dari server.
        harness.advance(const Duration(seconds: 1));
        expect(harness.cacheStore.activeEntryCount, 0);

        final refreshedCategories = await harness.service.getCategories(
          page: 1,
        );
        final refreshedProduct = await harness.service.getProductDetail(10);
        expect(harness.requestCount, 4);
        expect(
          refreshedCategories.items.first.name,
          isNot(initialCategories.items.first.name),
        );
        expect(refreshedProduct.name, isNot(initialProduct.name));
        expect(harness.cacheStore.activeEntryCount, 2);
      },
    );
  });

  group('CachedCatalogService - forceRefresh dan Invalidation', () {
    test(
      'forceRefresh: true memanggil server dan memperbarui cache yang sudah ada',
      () async {
        final harness = _TestHarness();

        final first = await harness.service.getProducts(page: 1);
        expect(harness.requestCount, 1);

        final refreshed = await harness.service.getProducts(
          page: 1,
          forceRefresh: true,
        );
        expect(harness.requestCount, 2);
        expect(refreshed.items.first.name, isNot(first.items.first.name));

        // Panggilan berikutnya tanpa forceRefresh mendapat versi terbaru dari cache.
        final afterRefresh = await harness.service.getProducts(page: 1);
        expect(harness.requestCount, 2);
        expect(afterRefresh.items.first.name, refreshed.items.first.name);
      },
    );

    test(
      'invalidateCache() menghapus seluruh entri cache sehingga panggilan berikutnya memanggil server',
      () async {
        final harness = _TestHarness();

        await harness.service.getCategories(page: 1);
        await harness.service.getCategoryDetail(5);
        await harness.service.getProducts(page: 1);
        await harness.service.getProductDetail(9);
        await harness.service.getProductsByCategory(5);
        expect(harness.requestCount, 5);
        expect(harness.cacheStore.activeEntryCount, 5);

        harness.service.invalidateCache();
        expect(harness.cacheStore.activeEntryCount, 0);

        await harness.service.getCategories(page: 1);
        await harness.service.getCategoryDetail(5);
        await harness.service.getProducts(page: 1);
        await harness.service.getProductDetail(9);
        await harness.service.getProductsByCategory(5);
        expect(harness.requestCount, 10);
      },
    );

    test(
      'CatalogCacheStore invalidateCategories dan invalidateProducts hanya menghapus domain terkait',
      () async {
        final harness = _TestHarness();

        await harness.service.getCategories(page: 1);
        await harness.service.getProductDetail(9);
        expect(harness.requestCount, 2);
        expect(harness.cacheStore.activeEntryCount, 2);

        harness.cacheStore.invalidateCategories();
        expect(harness.cacheStore.activeEntryCount, 1);

        // Produk masih dari cache, kategori fetch ulang.
        await harness.service.getProductDetail(9);
        expect(harness.requestCount, 2);
        await harness.service.getCategories(page: 1);
        expect(harness.requestCount, 3);

        harness.cacheStore.invalidateProducts();
        expect(harness.cacheStore.activeEntryCount, 1);

        await harness.service.getCategories(page: 1);
        expect(harness.requestCount, 3);
        await harness.service.getProductDetail(9);
        expect(harness.requestCount, 4);
      },
    );
  });

  group('CachedCatalogService - searchProducts Selalu Segar', () {
    test(
      'searchProducts selalu meneruskan request ke server tanpa memakai cache',
      () async {
        final harness = _TestHarness();

        final first = await harness.service.searchProducts(
          keyword: 'royal canin',
          categoryId: 1,
          minPrice: 10000,
          maxPrice: 200000,
          page: 1,
        );
        final second = await harness.service.searchProducts(
          keyword: 'royal canin',
          categoryId: 1,
          minPrice: 10000,
          maxPrice: 200000,
          page: 1,
        );

        expect(harness.requestCount, 2);
        expect(first.items.first.name, isNot(second.items.first.name));
        expect(harness.cacheStore.activeEntryCount, 0);
      },
    );
  });
}
