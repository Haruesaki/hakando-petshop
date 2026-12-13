import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/models/auth_response.dart';
import 'package:hakando/data/models/user_profile_dto.dart';
import 'package:hakando/data/repositories/auth_repository.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/domain/models/startup_session_result.dart';
import 'package:hakando/domain/models/user_profile.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/core/widgets/hakando_logo.dart';
import 'package:hakando/ui/features/auth/view_models/login_view_model.dart';
import 'package:hakando/ui/features/auth/views/login_view.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    this.errorToThrow,
    this.response = const AuthResponse(token: 'fake-token-123'),
  });

  final ApiException? errorToThrow;
  final AuthResponse response;
  String? lastEmail;
  bool? lastRememberMe;

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    lastEmail = email;
    lastRememberMe = rememberMe;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return response;
  }

  @override
  Future<StartupSessionResult> verifyStartupSession({
    List<PetItem> existingPets = const [],
  }) async {
    return const StartupSessionResult(
      status: StartupSessionStatus.authenticatedOnline,
    );
  }

  @override
  Future<void> logout() async {}
}

Widget _buildLoginTestApp(LoginViewModel viewModel) {
  return MaterialApp(
    theme: AppTheme.light,
    home: LoginView(viewModel: viewModel),
    routes: {
      AppRoutes.home: (_) => const Scaffold(
            body: Center(child: Text('Halaman Beranda')),
          ),
      AppRoutes.adminHome: (_) => const Scaffold(
            body: Center(child: Text('Halaman Beranda Admin')),
          ),
    },
  );
}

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
    final viewModel = LoginViewModel(authRepository: _FakeAuthRepository());
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(_buildLoginTestApp(viewModel));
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
    final viewModel = LoginViewModel(authRepository: _FakeAuthRepository());
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(_buildLoginTestApp(viewModel));
    await tester.pumpAndSettle();

    expect(viewModel.obscurePassword, isTrue);
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();
    expect(viewModel.obscurePassword, isFalse);

    expect(viewModel.rememberMe, isFalse);
    await tester.tap(find.text('Ingat saya'));
    await tester.pump();
    expect(viewModel.rememberMe, isTrue);
  });

  testWidgets('Validasi inline muncul saat kosong dan navigasi ke beranda saat login customer sukses',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeRepo = _FakeAuthRepository();
    final viewModel = LoginViewModel(authRepository: fakeRepo);
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(_buildLoginTestApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'siti@hakando.id');
    await tester.enterText(fields.at(1), 'rahasia123');
    await tester.pump();

    expect(find.text('Email wajib diisi.'), findsNothing);
    expect(find.text('Kata sandi wajib diisi.'), findsNothing);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(fakeRepo.lastEmail, 'siti@hakando.id');
    expect(find.text('Halaman Beranda'), findsOneWidget);
  });

  testWidgets('Navigasi ke beranda admin saat login admin sukses',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeRepo = _FakeAuthRepository(
      response: const AuthResponse(
        token: 'fake-admin-token',
        user: UserProfileDto(
          name: 'Admin Hakando',
          email: 'admin@hakando.id',
          role: 'admin',
        ),
      ),
    );
    final viewModel = LoginViewModel(authRepository: fakeRepo);
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(_buildLoginTestApp(viewModel));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'admin@hakando.id');
    await tester.enterText(fields.at(1), 'rahasia123');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(fakeRepo.lastEmail, 'admin@hakando.id');
    expect(find.text('Halaman Beranda Admin'), findsOneWidget);
  });

  testWidgets('Menampilkan pesan error API saat login gagal',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeRepo = _FakeAuthRepository(
      errorToThrow: const ApiException('Email atau kata sandi salah.'),
    );
    final viewModel = LoginViewModel(authRepository: fakeRepo);
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(_buildLoginTestApp(viewModel));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'siti@hakando.id');
    await tester.enterText(fields.at(1), 'rahasia123');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
  });

  testWidgets('Memenuhi pedoman aksesibilitas dan aman pada skala teks 2.0x',
      (WidgetTester tester) async {
    configureViewport(tester);
    final viewModel = LoginViewModel(authRepository: _FakeAuthRepository());
    addTearDown(viewModel.dispose);

    final semanticsHandle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(_buildLoginTestApp(viewModel));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(2.0),
            disableAnimations: true,
          ),
          child: _buildLoginTestApp(viewModel),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });
}
