import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/repositories/catalog_repository.dart';
import 'package:hakando/data/repositories/order_repository.dart';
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
import 'package:hakando/ui/features/cart/view_models/cart_view_model.dart';
import 'package:hakando/ui/features/cart/view_models/checkout_view_model.dart';
import 'package:hakando/ui/features/cart/views/cart_view.dart';
import 'package:hakando/ui/features/cart/views/checkout_view.dart';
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

  testWidgets(
      '10 - Keranjang ubah qty, pilih/hapus item, voucher, dan patuh a11y 2.0x',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final repo = CatalogRepository();
      final vm = CartViewModel(catalogRepository: repo);
      addTearDown(vm.dispose);

      await tester.pumpWidget(wrapScreen(CartView(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Keranjang (2)'), findsOneWidget);
      expect(find.text('Rp 313.000'), findsOneWidget);
      expect(find.text('Checkout (2)'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Tambah jumlah').first);
      await tester.pumpAndSettle();
      expect(find.text('Keranjang (3)'), findsOneWidget);
      expect(find.text('Rp 558.000'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Kurangi jumlah').first);
      await tester.pumpAndSettle();
      expect(find.text('Rp 313.000'), findsOneWidget);

      await tester.pumpWidget(
        wrapScreen(
          CartView(viewModel: vm),
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('12 - Checkout buat pesanan ke 07 - Pesanan dan patuh a11y',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final catalogRepo = CatalogRepository();
      final orderRepo = OrderRepository(catalogRepository: catalogRepo);
      final vm = CheckoutViewModel(
        catalogRepository: catalogRepo,
        orderRepository: orderRepo,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(wrapScreen(CheckoutView(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Checkout'), findsOneWidget);
      expect(find.text('Alamat Pengiriman'), findsOneWidget);
      expect(find.text('Rp 313.000'), findsNWidgets(2));

      await tester.tap(
        find.bySemanticsLabel(
          'Pilih pengiriman: Reguler (1–2 hari), Rp 15.000',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ekspres (Same Day)'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 326.000'), findsOneWidget);

      await tester.pumpWidget(
        wrapScreen(
          CheckoutView(viewModel: vm),
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Buat Pesanan'));
      await tester.pumpAndSettle();

      expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
      expect(orderRepo.orders.length, 4);
      expect(catalogRepo.cartCount, 0);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets(
      '10 - Keranjang menampilkan banner item tidak tersedia, HakandoNetworkImage, dan SnackBar error saat sync gagal',
      (WidgetTester tester) async {
    configureViewport(tester);
    FlutterSecureStorage.setMockInitialValues({
      'hakando_auth_token': '14|valid',
    });

    final tokenStorage = TokenStorageService();
    final sessionBus = AuthSessionBus(
      nowProvider: () => DateTime.utc(2026, 12, 13, 18, 0, 0),
    );
    addTearDown(sessionBus.dispose);

    var failNextSync = false;
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.method == 'GET' && request.url.path == '/api/cart') {
          if (failNextSync) {
            return http.Response(
              jsonEncode({'message': 'Gagal menyinkronkan keranjang'}),
              500,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 7,
                'status': 'active',
                'total_items': 2,
                'total_price': 150000,
                'items': [
                  {
                    'id': 501,
                    'quantity': 1,
                    'price': 90000,
                    'subtotal': 90000,
                    'product': {
                      'id': 101,
                      'name': 'Royal Canin Active',
                      'sku': 'RC-01',
                      'is_active': true,
                    },
                  },
                  {
                    'id': 502,
                    'quantity': 1,
                    'price': 60000,
                    'subtotal': 60000,
                    'product': {
                      'id': 102,
                      'name': 'Snack Kucing Nonaktif',
                      'sku': 'SN-02',
                      'is_active': false,
                    },
                  },
                ],
              },
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      }),
      tokenStorage: tokenStorage,
      sessionBus: sessionBus,
      baseUrl: 'https://mola.forloop.my.id/api',
      apiKey: 'test-api-key',
    );

    final catalogService = CachedCatalogService(
      catalogApiService: CatalogApiService(apiClient: apiClient),
      cacheStore: CatalogCacheStore(),
    );
    final cartSyncService = CartSyncService(
      cartApiService: CartApiService(apiClient: apiClient),
      sessionBus: sessionBus,
    );
    addTearDown(cartSyncService.dispose);

    final repo = CatalogRepository(
      cachedCatalogService: catalogService,
      cartSyncService: cartSyncService,
      tokenStorage: tokenStorage,
      enableRemoteApi: true,
    );
    final vm = CartViewModel(catalogRepository: repo);
    addTearDown(vm.dispose);

    final semanticsHandle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(wrapScreen(CartView(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(vm.hasUnavailableItems, isTrue);
      expect(find.text('1 produk di keranjang tidak tersedia'), findsOneWidget);
      expect(find.text('Royal Canin Active'), findsOneWidget);
      expect(find.text('Snack Kucing Nonaktif'), findsOneWidget);
      expect(find.text('Stok habis'), findsOneWidget);
      expect(find.byType(HakandoNetworkImage), findsNWidgets(2));
      expect(find.byType(RefreshIndicator), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      failNextSync = true;
      await vm.syncCart();
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Gagal menyinkronkan keranjang'), findsOneWidget);
      expect(find.text('Royal Canin Active'), findsOneWidget);
    } finally {
      semanticsHandle.dispose();
    }
  });
}
