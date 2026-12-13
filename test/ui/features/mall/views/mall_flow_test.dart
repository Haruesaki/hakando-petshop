import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/repositories/catalog_repository.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/core/widgets/hakando_filter_chip.dart';
import 'package:hakando/ui/features/mall/view_models/category_detail_view_model.dart';
import 'package:hakando/ui/features/mall/view_models/mall_view_model.dart';
import 'package:hakando/ui/features/mall/view_models/product_detail_view_model.dart';
import 'package:hakando/ui/features/mall/view_models/search_view_model.dart';
import 'package:hakando/ui/features/mall/views/category_detail_view.dart';
import 'package:hakando/ui/features/mall/views/mall_view.dart';
import 'package:hakando/ui/features/mall/views/product_detail_view.dart';
import 'package:hakando/ui/features/mall/views/search_view.dart';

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
}
