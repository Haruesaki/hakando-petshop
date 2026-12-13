import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/repositories/catalog_repository.dart';
import 'package:hakando/data/repositories/chat_repository.dart';
import 'package:hakando/data/repositories/order_repository.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/core/widgets/hakando_filter_chip.dart';
import 'package:hakando/ui/features/orders/view_models/orders_view_model.dart';
import 'package:hakando/ui/features/orders/views/orders_view.dart';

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

  testWidgets('07 - Pesanan filter status, bayar, lacak, dan patuh a11y 2.0x',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final catalogRepo = CatalogRepository();
      final orderRepo = OrderRepository(catalogRepository: catalogRepo);
      final chatRepo = ChatRepository(catalogRepository: catalogRepo);
      final vm = OrdersViewModel(
        orderRepository: orderRepo,
        catalogRepository: catalogRepo,
        chatRepository: chatRepo,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(wrapScreen(OrdersView(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Pesanan'), findsNWidgets(2));
      expect(find.text('Royal Canin Persian Adult 2kg'), findsOneWidget);
      expect(find.text('Bayar'), findsOneWidget);

      await tester.tap(find.text('Bayar'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi Pembayaran'), findsOneWidget);
      await tester.tap(find.text('Bayar Sekarang'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(HakandoFilterChip, 'Dikemas'));
      await tester.pumpAndSettle();
      expect(find.text('Chat Seller'), findsOneWidget);

      await tester.tap(find.widgetWithText(HakandoFilterChip, 'Semua'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        wrapScreen(
          OrdersView(viewModel: vm),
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
}
