import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/ui/core/theme/app_colors.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/core/widgets/hakando_back_app_bar.dart';
import 'package:hakando/ui/core/widgets/hakando_bottom_nav.dart';
import 'package:hakando/ui/core/widgets/hakando_filter_chip.dart';
import 'package:hakando/ui/core/widgets/hakando_product_card.dart';
import 'package:hakando/ui/core/widgets/hakando_quantity_stepper.dart';
import 'package:hakando/ui/core/widgets/hakando_secondary_button.dart';
import 'package:hakando/ui/core/widgets/hakando_status_badge.dart';
import 'package:hakando/ui/core/widgets/hakando_tab_app_bar.dart';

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

  Widget wrapScaffold(
    Widget child, {
    Widget? bottomNavigationBar,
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
        home: Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: child,
            ),
          ),
          bottomNavigationBar: bottomNavigationBar,
        ),
      ),
    );
  }

  Future<void> expectAllA11yGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  testWidgets('HakandoTabAppBar dan HakandoBottomNav memenuhi a11y dan interaktif',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      var chatTapped = false;
      var cartTapped = false;
      var selectedTab = 3;

      await tester.pumpWidget(
        wrapScaffold(
          HakandoTabAppBar(
            title: 'Mall',
            hasUnreadChat: true,
            cartCount: 2,
            onChatTap: () => chatTapped = true,
            onCartTap: () => cartTapped = true,
          ),
          bottomNavigationBar: HakandoBottomNav(
            currentIndex: selectedTab,
            lockedIndices: const {0, 1},
            onTap: (index) => selectedTab = index,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(HakandoTabAppBar),
          matching: find.text('Mall'),
        ),
        findsOneWidget,
      );
      expect(find.text('2'), findsOneWidget);
      expect(find.bySemanticsLabel('Chat, ada pesan belum dibaca'), findsOneWidget);
      expect(find.bySemanticsLabel('Keranjang, 2 barang'), findsOneWidget);
      await expectAllA11yGuidelines(tester);

      await tester.tap(find.bySemanticsLabel('Chat, ada pesan belum dibaca'));
      await tester.tap(find.bySemanticsLabel('Keranjang, 2 barang'));
      await tester.tap(find.text('Beranda'));
      await tester.pump();

      expect(chatTapped, isTrue);
      expect(cartTapped, isTrue);
      expect(selectedTab, 0);

      await tester.pumpWidget(
        wrapScaffold(
          HakandoTabAppBar(
            title: 'Mall',
            hasUnreadChat: true,
            cartCount: 120,
            onChatTap: () {},
            onCartTap: () {},
          ),
          bottomNavigationBar: HakandoBottomNav(
            currentIndex: 3,
            onTap: (_) {},
          ),
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('99+'), findsOneWidget);
      await expectAllA11yGuidelines(tester);
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets(
      'HakandoBackAppBar, HakandoSecondaryButton, HakandoFilterChip, dan HakandoStatusBadge aman dan patuh WCAG',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      var backTapped = false;
      var secondaryTapped = false;
      var chipSelected = false;

      await tester.pumpWidget(
        wrapScaffold(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HakandoBackAppBar(
                title: 'Daftar Akun',
                onBackTap: () => backTapped = true,
              ),
              const SizedBox(height: 16),
              HakandoSecondaryButton(
                label: 'Lihat Detail',
                onPressed: () => secondaryTapped = true,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  HakandoFilterChip(
                    label: 'Semua',
                    isSelected: chipSelected,
                    onTap: () => chipSelected = true,
                  ),
                  HakandoFilterChip(
                    label: 'Makanan',
                    isSelected: true,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  HakandoStatusBadge(status: HakandoOrderStatus.belumBayar),
                  HakandoStatusBadge(status: HakandoOrderStatus.dikemas),
                  HakandoStatusBadge(status: HakandoOrderStatus.dikirim),
                  HakandoStatusBadge(status: HakandoOrderStatus.selesai),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectAllA11yGuidelines(tester);

      await tester.tap(find.bySemanticsLabel('Kembali'));
      await tester.tap(find.text('Lihat Detail'));
      await tester.tap(find.text('Semua'));
      await tester.pump();

      expect(backTapped, isTrue);
      expect(secondaryTapped, isTrue);
      expect(chipSelected, isTrue);

      await tester.pumpWidget(
        wrapScaffold(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HakandoBackAppBar(title: 'Daftar Akun', onBackTap: () {}),
              const SizedBox(height: 12),
              HakandoSecondaryButton(label: 'Lihat Detail', onPressed: () {}),
              const SizedBox(height: 12),
              HakandoFilterChip(label: 'Semua', isSelected: true, onTap: () {}),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  HakandoStatusBadge(status: HakandoOrderStatus.belumBayar),
                  HakandoStatusBadge(status: HakandoOrderStatus.dikemas),
                  HakandoStatusBadge(status: HakandoOrderStatus.dikirim),
                  HakandoStatusBadge(status: HakandoOrderStatus.selesai),
                ],
              ),
            ],
          ),
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      await expectAllA11yGuidelines(tester);
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('HakandoProductCard dan HakandoQuantityStepper interaktif serta aman di textScale 2.0',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      var productTapped = false;
      var quantity = 2;

      await tester.pumpWidget(
        wrapScaffold(
          StatefulBuilder(
            builder: (context, setState) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 167,
                    child: HakandoProductCard(
                      name: 'Royal Canin Persian Adult 2kg',
                      category: 'Makanan Kucing',
                      priceLabel: 'Rp 245.000',
                      rating: 4.9,
                      soldCount: 120,
                      onTap: () => productTapped = true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  HakandoQuantityStepper(
                    quantity: quantity,
                    onDecrement: () => setState(() => quantity--),
                    onIncrement: () => setState(() => quantity++),
                  ),
                ],
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Royal Canin Persian Adult 2kg'), findsOneWidget);
      expect(find.text('4.9'), findsOneWidget);
      expect(find.text('• 120 terjual'), findsOneWidget);
      await expectAllA11yGuidelines(tester);

      await tester.tap(find.text('Royal Canin Persian Adult 2kg'));
      await tester.tap(find.bySemanticsLabel('Tambah jumlah'));
      await tester.pump();

      expect(productTapped, isTrue);
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Kurangi jumlah'));
      await tester.pump();
      expect(find.text('2'), findsOneWidget);

      await tester.pumpWidget(
        wrapScaffold(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 167,
                child: HakandoProductCard(
                  name: 'Royal Canin Persian Adult 2kg',
                  category: 'Makanan Kucing',
                  priceLabel: 'Rp 245.000',
                  rating: 4.9,
                  soldCount: 120,
                  onTap: () {},
                ),
              ),
              const SizedBox(height: 16),
              HakandoQuantityStepper(
                quantity: 1,
                onDecrement: () {},
                onIncrement: () {},
              ),
            ],
          ),
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      await expectAllA11yGuidelines(tester);
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('Navigasi keyboard Tab dan aktivasi Enter bekerja pada komponen core',
      (WidgetTester tester) async {
    configureViewport(tester);
    var tappedCount = 0;

    await tester.pumpWidget(
      wrapScaffold(
        HakandoFilterChip(
          label: 'Kucing',
          isSelected: false,
          onTap: () => tappedCount++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(tappedCount, 1);
  });
}
