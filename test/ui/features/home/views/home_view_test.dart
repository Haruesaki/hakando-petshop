import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/repositories/catalog_repository.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/features/home/view_models/home_view_model.dart';
import 'package:hakando/ui/features/home/views/home_view.dart';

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
}
