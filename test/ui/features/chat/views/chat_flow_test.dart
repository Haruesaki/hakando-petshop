import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/repositories/catalog_repository.dart';
import 'package:hakando/data/repositories/chat_repository.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/features/chat/view_models/chat_list_view_model.dart';
import 'package:hakando/ui/features/chat/view_models/chat_room_view_model.dart';
import 'package:hakando/ui/features/chat/views/chat_list_view.dart';
import 'package:hakando/ui/features/chat/views/chat_room_view.dart';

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

  testWidgets('13 - Daftar Chat filter, cari percakapan, dan patuh a11y 2.0x',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final catalogRepo = CatalogRepository();
      final chatRepo = ChatRepository(catalogRepository: catalogRepo);
      final vm = ChatListViewModel(chatRepository: chatRepo);
      addTearDown(vm.dispose);

      await tester.pumpWidget(wrapScreen(ChatListView(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Pesan & Chat'), findsOneWidget);
      expect(find.text('Hakando Official Store'), findsOneWidget);
      expect(find.text('Belum Dibaca (2)'), findsOneWidget);

      final infoFilter = find.text('Info Pesanan');
      await tester.ensureVisible(infoFilter);
      await tester.tap(infoFilter);
      await tester.pumpAndSettle();
      expect(find.text('Info Pesanan #HKD-20261205'), findsOneWidget);
      expect(find.text('Hakando Official Store'), findsNothing);

      final allFilter = find.text('Semua');
      await tester.ensureVisible(allFilter);
      await tester.tap(allFilter);
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        wrapScreen(
          ChatListView(viewModel: vm),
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

  testWidgets('11 - Chat Seller kirim pesan, quick reply, dan patuh a11y 2.0x',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final catalogRepo = CatalogRepository();
      final chatRepo = ChatRepository(catalogRepository: catalogRepo);
      final vm = ChatRoomViewModel(
        chatRepository: chatRepo,
        catalogRepository: catalogRepo,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(wrapScreen(ChatRoomView(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Hakando Official Store'), findsOneWidget);
      expect(find.text('Royal Canin Persian Adult 2kg'), findsOneWidget);

      await tester.tap(find.text('Expired kapan?'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('masa kedaluwarsa masih panjang hingga akhir 2027'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byType(TextField),
        'Apakah ada promo ongkir kak?',
      );
      await tester.tap(find.bySemanticsLabel('Kirim pesan'));
      await tester.pumpAndSettle();
      expect(find.text('Apakah ada promo ongkir kak?'), findsOneWidget);

      await tester.pumpWidget(
        wrapScreen(
          ChatRoomView(viewModel: vm),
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
