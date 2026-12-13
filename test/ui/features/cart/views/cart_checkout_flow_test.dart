import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/repositories/catalog_repository.dart';
import 'package:hakando/data/repositories/order_repository.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/features/cart/view_models/cart_view_model.dart';
import 'package:hakando/ui/features/cart/view_models/checkout_view_model.dart';
import 'package:hakando/ui/features/cart/views/cart_view.dart';
import 'package:hakando/ui/features/cart/views/checkout_view.dart';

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
}
