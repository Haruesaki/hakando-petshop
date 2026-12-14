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
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/core/widgets/hakando_network_image.dart';
import 'package:hakando/ui/features/home/view_models/home_view_model.dart';
import 'package:hakando/ui/features/home/views/home_view.dart';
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

  Widget wrapApp(
    HomeViewModel viewModel, {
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
        home: HomeView(viewModel: viewModel),
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }

  testWidgets('Menampilkan 05 - Beranda dan ekspansi kategori 05b',
      (WidgetTester tester) async {
    configureViewport(tester);
    final repo = CatalogRepository();
    final viewModel = HomeViewModel(catalogRepository: repo);
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(wrapApp(viewModel));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Siti!'), findsOneWidget);
    expect(find.text('Kebutuhan Mochi & Bobi hari ini'), findsOneWidget);
    expect(find.text('Diskon 20% Makanan Kucing'), findsOneWidget);
    expect(find.bySemanticsLabel('Kategori Kucing'), findsOneWidget);
    expect(find.bySemanticsLabel('Kategori Perawatan'), findsOneWidget);
    expect(find.text('Vitamin'), findsNothing);
    expect(find.text('Royal Canin Persian Adult 2kg'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Lihat semua kategori'));
    await tester.pumpAndSettle();

    expect(find.text('Tutup'), findsOneWidget);
    expect(find.text('Vitamin'), findsOneWidget);
    expect(find.text('Mainan'), findsOneWidget);
    expect(find.text('Pasir'), findsOneWidget);
    expect(find.text('Aksesoris'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Tutup daftar kategori'));
    await tester.pumpAndSettle();
    expect(find.text('Vitamin'), findsNothing);
  });

  testWidgets('Navigasi dari Beranda ke Pencarian, Detail Kategori, dan Detail Barang',
      (WidgetTester tester) async {
    configureViewport(tester);
    final repo = CatalogRepository();
    final viewModel = HomeViewModel(catalogRepository: repo);
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(wrapApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cari makanan kucing, pasir, vitamin...'));
    await tester.pumpAndSettle();
    expect(find.text('Terakhir Dicari'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kucing'));
    await tester.pumpAndSettle();
    expect(find.text('Kategori: Kucing'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();

    final productFinder = find.text('Royal Canin Persian Adult 2kg');
    await tester.ensureVisible(productFinder);
    await tester.tap(productFinder);
    await tester.pumpAndSettle();
    expect(find.text('Beli Sekarang'), findsOneWidget);
  });

  testWidgets('HomeView memenuhi pedoman a11y dan aman pada skala teks 2.0x',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final repo = CatalogRepository();
      final viewModel = HomeViewModel(catalogRepository: repo);
      addTearDown(viewModel.dispose);

      await tester.pumpWidget(wrapApp(viewModel));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      viewModel.toggleCategoriesExpanded();
      await tester.pumpWidget(
        wrapApp(viewModel, textScale: 2.0, disableAnimations: true),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(find.text('Aksesoris'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets(
      'HomeView merender data remote, fallback HakandoNetworkImage, dan banner error muat ulang',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      FlutterSecureStorage.setMockInitialValues({});
      final tokenStorage = TokenStorageService();
      final sessionBus = AuthSessionBus();
      addTearDown(() async => sessionBus.dispose());

      var failCatalog = true;
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (failCatalog) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Server sedang sibuk'}),
              500,
            );
          }
          if (request.url.path == '/api/categories') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 11,
                    'name': 'Nutrisi Hewan Anabul',
                    'slug': 'nutrisi-hewan-anabul',
                    'description': 'Pilihan bergizi',
                    'image_url': 'https://example.invalid/cat-broken.png',
                    'is_active': true,
                    'products_count': 2,
                  },
                ],
                'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
              }),
              200,
            );
          }
          if (request.url.path == '/api/products/category/11') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 201,
                    'name': 'Vitamin Super Panjang Anabul 500ml',
                    'sku': 'VIT-500',
                    'description': 'Suplemen lengkap',
                    'price': '12500000',
                    'stock': 4,
                    'is_active': true,
                    'image_url': '',
                    'category': {
                      'id': 11,
                      'name': 'Nutrisi Anabul',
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
      final viewModel = HomeViewModel(catalogRepository: repo);
      addTearDown(viewModel.dispose);

      await tester.pumpWidget(wrapApp(viewModel));
      await tester.pumpAndSettle();

      expect(find.text('Server sedang sibuk'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      failCatalog = false;
      await tester.tap(find.bySemanticsLabel('Muat ulang katalog'));
      await tester.pumpAndSettle();

      expect(find.text('Server sedang sibuk'), findsNothing);
      expect(find.text('Nutrisi Hewan Anabul'), findsAtLeastNWidgets(1));
      expect(find.text('Vitamin Super Panjang Anabul 500ml'), findsOneWidget);
      expect(find.text('Rp 12.500.000'), findsOneWidget);
      expect(find.byType(HakandoNetworkImage), findsAtLeastNWidgets(2));
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });
}
