import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/models/auth_response.dart';
import 'package:hakando/data/repositories/auth_repository.dart';
import 'package:hakando/data/repositories/registration_repository.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/domain/models/startup_session_result.dart';
import 'package:hakando/domain/models/user_profile.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/core/widgets/hakando_logo.dart';
import 'package:hakando/ui/features/auth/view_models/login_view_model.dart';
import 'package:hakando/ui/features/auth/view_models/register_view_model.dart';
import 'package:hakando/ui/features/auth/views/login_view.dart';
import 'package:hakando/ui/features/auth/views/register_view.dart';

class _StubAuthRepository implements AuthRepository {
  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    return const AuthResponse(token: 'stub');
  }

  @override
  Future<StartupSessionResult> verifyStartupSession({
    List<PetItem> existingPets = const [],
  }) async {
    return const StartupSessionResult(
      status: StartupSessionStatus.unauthenticated,
    );
  }

  @override
  Future<void> logout() async {}
}

class _FakeRegistrationRepository implements RegistrationRepository {
  _FakeRegistrationRepository({this.errorToThrow});

  final ApiException? errorToThrow;
  int registerCallCount = 0;
  String? lastName;
  String? lastEmail;
  String? lastPassword;
  String? lastPasswordConfirmation;
  String? lastPhone;
  bool? lastRememberMe;

  @override
  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    String? passwordConfirmation,
    String? phone,
    bool rememberMe = false,
  }) async {
    registerCallCount++;
    lastName = name;
    lastEmail = email;
    lastPassword = password;
    lastPasswordConfirmation = passwordConfirmation;
    lastPhone = phone;
    lastRememberMe = rememberMe;

    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return const AuthResponse(token: 'fake-register-token');
  }
}

Widget _buildRegisterWithLoginRouteApp(RegisterViewModel viewModel) {
  return MaterialApp(
    theme: AppTheme.light,
    home: RegisterView(viewModel: viewModel),
    routes: {
      AppRoutes.login: (context) {
        final args = ModalRoute.of(context)?.settings.arguments;
        final notice = args is LoginRouteArguments ? args.noticeMessage : null;
        return Scaffold(
          body: Center(child: Text(notice ?? 'Halaman Masuk')),
        );
      },
    },
  );
}

Widget _buildRegisterTestApp(
  RegisterViewModel viewModel, {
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
      home: RegisterView(viewModel: viewModel),
      onGenerateRoute: AppRoutes.onGenerateRoute,
    ),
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

  testWidgets('Menampilkan seluruh elemen 04 - Daftar pada 390x844 tanpa overflow',
      (WidgetTester tester) async {
    configureViewport(tester);
    final viewModel = RegisterViewModel();
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(_buildRegisterTestApp(viewModel));
    await tester.pumpAndSettle();

    expect(find.byType(HakandoLogo), findsOneWidget);
    expect(find.text('Hakando'), findsOneWidget);
    expect(find.text('Petshop'), findsOneWidget);
    expect(find.text('Buat Akun Baru'), findsOneWidget);
    expect(find.text('Nama Lengkap'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Nomor HP'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Konfirmasi Kata Sandi'), findsOneWidget);
    expect(
      find.text('Saya setuju dengan Syarat & Ketentuan Hakando'),
      findsOneWidget,
    );
    expect(find.text('Daftar Sekarang'), findsOneWidget);
    expect(find.text('Sudah punya akun?'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Validasi inline, toggle visibilitas sandi, dan submit pendaftaran bekerja',
      (WidgetTester tester) async {
    configureViewport(tester);
    String? registeredEmail;
    final viewModel = RegisterViewModel(
      onRegister: ({
        required String fullName,
        required String email,
        required String phone,
        required String password,
      }) async {
        registeredEmail = email;
      },
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RegisterView(viewModel: viewModel),
        routes: {
          AppRoutes.login: (context) {
            final args = ModalRoute.of(context)?.settings.arguments;
            final notice =
                args is LoginRouteArguments ? args.noticeMessage : null;
            return Scaffold(
              body: Center(child: Text(notice ?? 'Halaman Masuk')),
            );
          },
        },
      ),
    );
    await tester.pumpAndSettle();

    final submitBtn = find.text('Daftar Sekarang');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Nomor HP wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
    expect(find.text('Konfirmasi kata sandi wajib diisi.'), findsOneWidget);
    expect(
      find.text('Anda harus menyetujui Syarat & Ketentuan Hakando.'),
      findsOneWidget,
    );

    // Uji toggle visibilitas kedua field sandi secara independen dengan label unik.
    expect(viewModel.obscurePassword, isTrue);
    expect(viewModel.obscureConfirmPassword, isTrue);
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();
    expect(viewModel.obscurePassword, isFalse);
    expect(viewModel.obscureConfirmPassword, isTrue);
    expect(
      find.byTooltip('Tampilkan konfirmasi kata sandi'),
      findsOneWidget,
    );
    expect(viewModel.fullNameFocusNode.hasFocus, isTrue);

    // Isi seluruh field dengan format valid namun password tidak cocok dulu.
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'Siti Rahma');
    await tester.enterText(textFields.at(1), 'siti@hakando.id');
    await tester.enterText(textFields.at(2), '081234567890');
    await tester.enterText(textFields.at(3), 'rahasia123');
    await tester.enterText(textFields.at(4), 'berbeda123');

    final termsCheckbox =
        find.text('Saya setuju dengan Syarat & Ketentuan Hakando');
    await tester.ensureVisible(termsCheckbox);
    await tester.tap(termsCheckbox);
    await tester.pump();
    expect(viewModel.acceptedTerms, isTrue);

    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);

    // Perbaiki konfirmasi kata sandi dan kirim ulang.
    await tester.enterText(textFields.at(4), 'rahasia123');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(registeredEmail, 'siti@hakando.id');
    expect(
      find.text(
        'Akun siti@hakando.id berhasil dibuat. Silakan masuk dengan akun baru Anda.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Navigasi dari LoginView ke RegisterView dan kembali ke Masuk berjalan',
      (WidgetTester tester) async {
    configureViewport(tester);
    final loginVm = LoginViewModel(authRepository: _StubAuthRepository());
    addTearDown(loginVm.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LoginView(viewModel: loginVm),
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
    await tester.pumpAndSettle();

    final goToRegister = find.text('Daftar Sekarang');
    await tester.ensureVisible(goToRegister);
    await tester.tap(goToRegister);
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun Baru'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang Kembali!'), findsOneWidget);
  });

  testWidgets('Memenuhi pedoman aksesibilitas dan aman pada skala teks 2.0x',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final viewModel = RegisterViewModel();
      addTearDown(viewModel.dispose);

      await tester.pumpWidget(_buildRegisterTestApp(viewModel));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.pumpWidget(
        _buildRegisterTestApp(
          viewModel,
          textScale: 2.0,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(find.text('Buat Akun Baru'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verifikasi seluruh pedoman aksesibilitas tetap lulus saat error inline tampil.
      final submitBtn = find.text('Daftar Sekarang');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    } finally {
      semanticsHandle.dispose();
    }
  });

  Future<void> fillAndSubmitValidRegisterForm(WidgetTester tester) async {
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'Siti Rahma');
    await tester.enterText(textFields.at(1), 'siti@hakando.id');
    await tester.enterText(textFields.at(2), '081234567890');
    await tester.enterText(textFields.at(3), 'rahasia123');
    await tester.enterText(textFields.at(4), 'rahasia123');

    final termsCheckbox =
        find.text('Saya setuju dengan Syarat & Ketentuan Hakando');
    await tester.ensureVisible(termsCheckbox);
    await tester.tap(termsCheckbox);
    await tester.pump();

    final submitBtn = find.text('Daftar Sekarang');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();
  }

  testWidgets(
      'Memanggil RegistrationRepository.register saat onRegister null dan menavigasi ke Masuk',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeRepo = _FakeRegistrationRepository();
    final viewModel = RegisterViewModel(registrationRepository: fakeRepo);
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(_buildRegisterWithLoginRouteApp(viewModel));
    await tester.pumpAndSettle();
    await fillAndSubmitValidRegisterForm(tester);

    expect(fakeRepo.registerCallCount, 1);
    expect(fakeRepo.lastName, 'Siti Rahma');
    expect(fakeRepo.lastEmail, 'siti@hakando.id');
    expect(fakeRepo.lastPhone, '081234567890');
    expect(fakeRepo.lastPassword, 'rahasia123');
    expect(fakeRepo.lastPasswordConfirmation, 'rahasia123');
    expect(fakeRepo.lastRememberMe, isFalse);
    expect(
      find.text(
        'Akun siti@hakando.id berhasil dibuat. Silakan masuk dengan akun baru Anda.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'Menampilkan SnackBar error ApiException saat RegistrationRepository gagal',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeRepo = _FakeRegistrationRepository(
      errorToThrow: const ApiException(
        'Email sudah terdaftar.',
        statusCode: 422,
      ),
    );
    final viewModel = RegisterViewModel(registrationRepository: fakeRepo);
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(_buildRegisterWithLoginRouteApp(viewModel));
    await tester.pumpAndSettle();
    await fillAndSubmitValidRegisterForm(tester);

    expect(fakeRepo.registerCallCount, 1);
    expect(viewModel.submitError, 'Email sudah terdaftar.');
    expect(find.text('Email sudah terdaftar.'), findsOneWidget);
    expect(find.byType(RegisterView), findsOneWidget);
  });
}
