import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/repositories/catalog_repository.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/auth_session_bus.dart';
import 'package:hakando/data/services/cached_catalog_service.dart';
import 'package:hakando/data/services/cart_api_service.dart';
import 'package:hakando/data/services/cart_sync_service.dart';
import 'package:hakando/data/services/catalog_api_service.dart';
import 'package:hakando/data/services/catalog_cache_store.dart';
import 'package:hakando/data/services/search_debouncer.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:hakando/domain/models/catalog_models.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/core/widgets/hakando_filter_chip.dart';
import 'package:hakando/ui/core/widgets/hakando_network_image.dart';
import 'package:hakando/ui/features/mall/view_models/category_detail_view_model.dart';
import 'package:hakando/ui/features/mall/view_models/mall_view_model.dart';
import 'package:hakando/ui/features/mall/view_models/product_detail_view_model.dart';
import 'package:hakando/ui/features/mall/view_models/search_view_model.dart';
import 'package:hakando/ui/features/mall/views/category_detail_view.dart';
import 'package:hakando/ui/features/mall/views/mall_view.dart';
import 'package:hakando/ui/features/mall/views/product_detail_view.dart';
import 'package:hakando/ui/features/mall/views/search_view.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget wrapScreen(
    Widget child, {
    double textScale = 1.0,
    bool disableAnimations = false,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: MaterialApp(
        theme: AppTheme.light,
        home: child,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }

  Future<void> expectAllA11y(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  testWidgets('06 - Mall mendukung filter kategori, sort bottom sheet, dan a11y 2.0x',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final repo = CatalogRepository();
      final vm = MallViewModel(catalogRepository: repo);
      addTearDown(vm.dispose);

      await tester.pumpWidget(wrapScreen(MallView(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Menampilkan 10 produk'), findsOneWidget);
      await expectAllA11y(tester);

      await tester.tap(find.widgetWithText(HakandoFilterChip, 'Perawatan'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 1 produk'), findsOneWidget);
      expect(find.text('Shampo Kucing Anti Jamur 250ml'), findsOneWidget);

      await tester.tap(find.text('Semua'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Filter dan urutkan produk'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Termurah'));
      await tester.pumpAndSettle();
      expect(find.text('Termurah'), findsOneWidget);

      await tester.pumpWidget(
        wrapScreen(
          MallView(viewModel: vm),
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('14 - Detail Kategori memfilter sub-kategori dan memenuhi a11y',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final repo = CatalogRepository();
      final vm = CategoryDetailViewModel(
        categoryId: 'kucing',
        catalogRepository: repo,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        wrapScreen(CategoryDetailView(categoryId: 'kucing', viewModel: vm)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kategori: Kucing'), findsOneWidget);
      expect(find.text('32 Produk'), findsOneWidget);
      await expectAllA11y(tester);

      await tester.tap(find.text('Wet Food'));
      await tester.pumpAndSettle();
      expect(find.text('Me-O Creamy Treats Salmon 4x15g'), findsOneWidget);

      await tester.pumpWidget(
        wrapScreen(
          CategoryDetailView(categoryId: 'kucing', viewModel: vm),
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('09 - Pencarian menyaring hasil cepat, hapus riwayat, dan patuh a11y',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final repo = CatalogRepository();
      final vm = SearchViewModel(catalogRepository: repo);
      addTearDown(vm.dispose);

      await tester.pumpWidget(wrapScreen(SearchView(viewModel: vm)));
      await tester.pumpAndSettle();

      await expectAllA11y(tester);

      await tester.enterText(find.byType(TextField), 'Whiskas');
      await tester.pump();
      expect(find.text('Whiskas Tuna Dewasa 1.2kg'), findsOneWidget);
      expect(find.text('Royal Canin Persian Adult 2kg'), findsNothing);

      await tester.tap(find.byTooltip('Hapus kata kunci'));
      await tester.pump();
      expect(vm.query, isEmpty);

      await tester.tap(find.bySemanticsLabel('Hapus riwayat Royal Canin'));
      await tester.pump();
      expect(find.text('Royal Canin'), findsNothing);

      // Uji kata kunci panjang pada chip riwayat dan skala teks 2.0x.
      vm.applyKeyword('Makanan Kucing Persia Dewasa Anti Hairball');
      await tester.pumpWidget(
        wrapScreen(
          SearchView(viewModel: vm),
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pump();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('08 - Detail Barang pilih varian, favorit, tambah keranjang, dan patuh a11y',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final repo = CatalogRepository(initialCartCount: 2);
      final product = repo.getAllProducts().first;
      final vm = ProductDetailViewModel(
        product: product,
        catalogRepository: repo,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        wrapScreen(ProductDetailView(product: product, viewModel: vm)),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 / 4'), findsOneWidget);
      expect(find.text('Chat Seller'), findsNothing); // semanticLabel only
      expect(find.bySemanticsLabel('Chat Seller'), findsOneWidget);
      expect(find.text('+ Keranjang'), findsOneWidget);
      expect(find.text('Beli Sekarang'), findsOneWidget);
      await expectAllA11y(tester);

      await tester.tap(find.text('4kg'));
      await tester.pump();
      expect(vm.selectedVariant, '4kg');

      await tester.tap(find.bySemanticsLabel('Simpan produk ke favorit'));
      await tester.pump();
      expect(vm.isFavorite, isTrue);

      await tester.tap(find.text('+ Keranjang'));
      await tester.pumpAndSettle();
      expect(repo.cartCount, 3);
      expect(find.bySemanticsLabel('Keranjang, 3 barang'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Foto produk berikutnya'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 4'), findsOneWidget);

      await tester.pumpWidget(
        wrapScreen(
          ProductDetailView(product: product, viewModel: vm),
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      // Buka bottom sheet ulasan pada skala 2.0x dan pastikan tidak overflow.
      ScaffoldMessenger.of(
        tester.element(find.byType(ProductDetailView)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      final reviewFinder = find.textContaining('Sari P.');
      await tester.ensureVisible(reviewFinder);
      await tester.pumpAndSettle();
      await tester.tap(reviewFinder);
      await tester.pumpAndSettle();
      expect(find.text('Ulasan Pembeli'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets(
      'ProductDetailView stok 0 menampilkan Stok Habis, menonaktifkan CTA, dan aman fallback imageUrl',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final repo = CatalogRepository(initialCartCount: 2);
      const outOfStockProduct = ProductItem(
        id: 'prod-oos',
        name: 'Pasir Tofu Lavender 7L',
        categoryId: 'pasir',
        categoryLabel: 'Pasir Kucing',
        subCategory: 'Pasir',
        price: 59000,
        rating: 4.8,
        reviewCount: 10,
        soldCount: 25,
        stock: 0,
        description: 'Pasir wangi lavender bebas debu.',
        variants: ['7L'],
        gallerySlideCount: 2,
        imageUrl: 'https://example.invalid/broken-image.jpg',
      );
      final vm = ProductDetailViewModel(
        product: outOfStockProduct,
        catalogRepository: repo,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        wrapScreen(ProductDetailView(product: outOfStockProduct, viewModel: vm)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Stok Habis'), findsOneWidget);
      expect(find.byType(HakandoNetworkImage), findsOneWidget);

      await tester.tap(find.text('+ Keranjang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beli Sekarang'));
      await tester.pumpAndSettle();

      expect(repo.cartCount, 2);
      expect(await vm.addToCart(), isFalse);
      expect(vm.cartError, isNotNull);
      expect(find.text('Pasir Tofu Lavender 7L'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  test('SearchViewModel melakukan debounce dan menolak hasil remote usang (epoch guard)',
      () async {
    FlutterSecureStorage.setMockInitialValues({});
    final tokenStorage = TokenStorageService();
    final sessionBus = AuthSessionBus();
    addTearDown(() async => sessionBus.dispose());

    final firstSearchGate = Completer<http.Response>();
    final requestedQueries = <String>[];

    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/categories') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 10,
                  'name': 'Makanan Hewan',
                  'slug': 'makanan-hewan',
                  'description': 'Kategori toko hewan',
                  'image_url': '',
                  'is_active': true,
                  'products_count': 2,
                },
              ],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
            }),
            200,
          );
        }
        if (request.url.path == '/api/products/category/10') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 0},
            }),
            200,
          );
        }
        if (request.url.path == '/api/products/search') {
          final keyword = request.url.queryParameters['keyword'] ??
              request.url.queryParameters['q'] ??
              request.url.queryParameters['search'] ??
              '';
          requestedQueries.add(keyword);
          if (keyword == 'kucing') {
            return firstSearchGate.future;
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 302,
                  'name': 'Snack Anjing Remote',
                  'sku': 'SNK-02',
                  'description': 'Camilan anjing',
                  'price': '45000',
                  'stock': 12,
                  'is_active': true,
                  'image_url': '',
                  'category': {
                    'id': 10,
                    'name': 'HDK',
                    'slug': 'hdk',
                  },
                },
              ],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      }),
      tokenStorage: tokenStorage,
      sessionBus: sessionBus,
      baseUrl: 'https://mola.forloop.my.id/api',
      apiKey: 'test-key',
    );
    final cartSyncService = CartSyncService(
      cartApiService: CartApiService(apiClient: apiClient),
      sessionBus: sessionBus,
    );
    addTearDown(cartSyncService.dispose);

    final repo = CatalogRepository(
      cachedCatalogService: CachedCatalogService(
        catalogApiService: CatalogApiService(apiClient: apiClient),
        cacheStore: CatalogCacheStore(),
      ),
      cartSyncService: cartSyncService,
      tokenStorage: tokenStorage,
      enableRemoteApi: true,
    );
    final vm = SearchViewModel(
      catalogRepository: repo,
      debouncer: SearchDebouncer(delay: const Duration(milliseconds: 30)),
    );
    addTearDown(vm.dispose);

    // Query beruntun dalam jendela debounce hanya mengeksekusi query terakhir ('kucing').
    vm.onQueryChanged('ku');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    vm.onQueryChanged('kucing');
    expect(requestedQueries, isEmpty);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(requestedQueries, ['kucing']);
    expect(vm.isSearchingRemote, isTrue);

    // Query baru ('anjing') berjalan sebelum respons 'kucing' selesai.
    vm.onQueryChanged('anjing');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(requestedQueries, ['kucing', 'anjing']);
    expect(vm.quickResults.map((p) => p.name), ['Snack Anjing Remote']);
    expect(vm.isSearchingRemote, isFalse);

    // Respons lama 'kucing' datang belakangan dan tidak boleh menimpa 'anjing'.
    firstSearchGate.complete(
      http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 301,
              'name': 'Produk Kucing Usang',
              'sku': 'CAT-01',
              'description': 'Hasil lama',
              'price': '30000',
              'stock': 5,
              'is_active': true,
            },
          ],
          'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
        }),
        200,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(vm.quickResults.map((p) => p.name), ['Snack Anjing Remote']);

    // Query < 2 karakter kembali memakai filter lokal dan membatalkan hasil remote.
    vm.onQueryChanged('a');
    expect(vm.isSearchingRemote, isFalse);
    expect(
      vm.quickResults.any((p) => p.name == 'Produk Kucing Usang'),
      isFalse,
    );
  });

  testWidgets(
      'MallView mendukung kategori dinamis server, paginasi Muat Lebih Banyak, dan fallback HakandoNetworkImage',
      (WidgetTester tester) async {
    configureViewport(tester);
    FlutterSecureStorage.setMockInitialValues({});
    final tokenStorage = TokenStorageService();
    final sessionBus = AuthSessionBus();
    addTearDown(() async => sessionBus.dispose());

    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/categories') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 15,
                  'name': 'Grooming Hewan Spa',
                  'slug': 'grooming-hewan-spa',
                  'description': 'Mandi sehat',
                  'image_url': '',
                  'is_active': true,
                  'products_count': 2,
                },
              ],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
            }),
            200,
          );
        }
        if (request.url.path == '/api/products/category/15') {
          final page = request.url.queryParameters['page'] ?? '1';
          if (page == '1') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 401,
                    'name': 'Sabun Bulu Halus Halaman 1',
                    'sku': 'GRM-1',
                    'price': '55000',
                    'stock': 8,
                    'is_active': true,
                    'image_url': 'https://example.invalid/p1.png',
                    'category': {
                      'id': 15,
                      'name': 'Grooming Spa',
                      'slug': 'hdk',
                    },
                  },
                ],
                'meta': {'current_page': 1, 'last_page': 2, 'total': 2},
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 402,
                  'name': 'Sisir Lembut Halaman 2',
                  'sku': 'GRM-2',
                  'price': '40000',
                  'stock': 6,
                  'is_active': true,
                  'image_url': '',
                  'category': {
                    'id': 15,
                    'name': 'Grooming Spa',
                    'slug': 'hdk',
                  },
                },
              ],
              'meta': {'current_page': 2, 'last_page': 2, 'total': 2},
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      }),
      tokenStorage: tokenStorage,
      sessionBus: sessionBus,
      baseUrl: 'https://mola.forloop.my.id/api',
      apiKey: 'test-key',
    );
    final cartSyncService = CartSyncService(
      cartApiService: CartApiService(apiClient: apiClient),
      sessionBus: sessionBus,
    );
    addTearDown(cartSyncService.dispose);

    final repo = CatalogRepository(
      cachedCatalogService: CachedCatalogService(
        catalogApiService: CatalogApiService(apiClient: apiClient),
        cacheStore: CatalogCacheStore(),
      ),
      cartSyncService: cartSyncService,
      tokenStorage: tokenStorage,
      enableRemoteApi: true,
    );
    final vm = MallViewModel(catalogRepository: repo);
    addTearDown(vm.dispose);

    await tester.pumpWidget(wrapScreen(MallView(viewModel: vm)));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(HakandoFilterChip, 'Grooming Hewan Spa'), findsOneWidget);
    expect(find.text('Sabun Bulu Halus Halaman 1'), findsOneWidget);
    expect(find.text('Muat Lebih Banyak'), findsOneWidget);
    expect(find.byType(HakandoNetworkImage), findsAtLeastNWidgets(1));

    await tester.tap(find.widgetWithText(HakandoFilterChip, 'Grooming Hewan Spa'));
    await tester.pumpAndSettle();
    expect(find.text('Sabun Bulu Halus Halaman 1'), findsOneWidget);

    await tester.tap(find.text('Muat Lebih Banyak'));
    await tester.pumpAndSettle();

    expect(find.text('Sisir Lembut Halaman 2'), findsOneWidget);
    expect(find.text('Muat Lebih Banyak'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
