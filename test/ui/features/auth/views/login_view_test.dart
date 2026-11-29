import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/hakando_app.dart';
import 'package:hakando/ui/core/widgets/hakando_logo.dart';
import 'package:hakando/ui/features/auth/view_models/login_view_model.dart';
import 'package:hakando/ui/features/auth/views/login_view.dart';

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

  testWidgets('Menampilkan seluruh elemen 02 - Masuk pada 390x844 tanpa overflow',
      (WidgetTester tester) async {
    configureViewport(tester);

    await tester.pumpWidget(const HakandoApp());
    await tester.pumpAndSettle();

    expect(find.byType(HakandoLogo), findsOneWidget);
    expect(find.text('Hakando'), findsOneWidget);
    expect(find.text('Petshop'), findsOneWidget);
    expect(find.text('Selamat Datang Kembali!'), findsOneWidget);
    expect(find.text('Email atau Nomor HP'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Ingat saya'), findsOneWidget);
    expect(find.text('Lupa kata sandi?'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(
      find.text('Khusus kebutuhan hewan peliharaan terpercaya'),
      findsOneWidget,
    );
    expect(find.text('Belum punya akun?'), findsOneWidget);
    expect(find.text('Daftar Sekarang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Toggle visibilitas kata sandi dan checkbox Ingat saya berfungsi',
      (WidgetTester tester) async {
    configureViewport(tester);
    final viewModel = LoginViewModel();
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      MaterialApp(home: LoginView(viewModel: viewModel)),
    );
    await tester.pumpAndSettle();

    expect(viewModel.obscurePassword, isTrue);
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();
    expect(viewModel.obscurePassword, isFalse);

    expect(viewModel.rememberMe, isTrue);
    await tester.tap(find.text('Ingat saya'));
    await tester.pump();
    expect(viewModel.rememberMe, isFalse);
  });

  testWidgets('Validasi inline muncul saat kosong dan lolos saat input valid',
      (WidgetTester tester) async {
    configureViewport(tester);

    await tester.pumpWidget(const HakandoApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email atau nomor HP wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'siti@hakando.id');
    await tester.enterText(fields.at(1), 'rahasia123');
    await tester.pump();

    expect(find.text('Email atau nomor HP wajib diisi.'), findsNothing);
    expect(find.text('Kata sandi wajib diisi.'), findsNothing);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(
      find.text('Validasi berhasil! Halaman Beranda segera menyusul.'),
      findsOneWidget,
    );
  });

  testWidgets('Memenuhi pedoman aksesibilitas dan aman pada skala teks 2.0x',
      (WidgetTester tester) async {
    configureViewport(tester);

    final semanticsHandle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(const HakandoApp());
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      // Uji ulang pada skala teks sistem 2.0x agar tidak terjadi clipping/overflow.
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(2.0),
          ),
          child: const HakandoApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });
}
