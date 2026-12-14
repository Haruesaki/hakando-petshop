import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/app/hakando_app.dart';
import 'package:hakando/data/models/auth_response.dart';
import 'package:hakando/data/repositories/auth_repository.dart';
import 'package:hakando/data/repositories/catalog_repository.dart';
import 'package:hakando/data/services/auth_session_bus.dart';
import 'package:hakando/domain/models/startup_session_result.dart';
import 'package:hakando/domain/models/user_profile.dart';
import 'package:hakando/ui/core/widgets/hakando_logo.dart';
import 'package:hakando/ui/features/auth/views/login_view.dart';
import 'package:hakando/ui/features/home/views/home_view.dart';
import 'package:hakando/ui/features/splash/view_models/splash_view_model.dart';
import 'package:hakando/ui/features/splash/views/splash_view.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.result);

  final StartupSessionResult result;
  int verifyCallCount = 0;

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    return const AuthResponse(token: 'fake-token');
  }

  @override
  Future<StartupSessionResult> verifyStartupSession({
    List<PetItem> existingPets = const [],
  }) async {
    verifyCallCount++;
    return result;
  }

  @override
  Future<void> logout() async {}
}

MaterialApp _buildTestApp(Widget home, {WidgetBuilder? homeBuilder}) {
  return MaterialApp(
    home: home,
    routes: {
      AppRoutes.login: AppRoutes.routes[AppRoutes.login]!,
      AppRoutes.home: homeBuilder ??
          (_) => const Scaffold(
                body: Center(child: Text('Halaman Beranda')),
              ),
      AppRoutes.adminHome: (_) => const Scaffold(
            body: Center(child: Text('Halaman Beranda Admin')),
          ),
    },
  );
}

double _effectiveOpacityFor(WidgetTester tester, Finder target) {
  final element = tester.element(target);
  double opacity = 1.0;
  element.visitAncestorElements((ancestor) {
    final renderObject = ancestor.renderObject;
    if (renderObject is RenderAnimatedOpacity) {
      opacity *= renderObject.opacity.value;
    } else if (renderObject is RenderOpacity) {
      opacity *= renderObject.opacity;
    }
    return true;
  });
  return opacity;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
      'Logo dan judul Hakando langsung terlihat penuh sejak Frame 0 dan tidak melompat saat jeda awal',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeAuth = _FakeAuthRepository(
      const StartupSessionResult(status: StartupSessionStatus.unauthenticated),
    );
    final viewModel = SplashViewModel(
      authRepository: fakeAuth,
      minimumDuration: const Duration(milliseconds: 600),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      _buildTestApp(SplashView(viewModel: viewModel)),
    );

    // Frame 0: elemen inti harus langsung tampak penuh (opacity 1.0).
    expect(_effectiveOpacityFor(tester, find.byType(HakandoLogo)), 1.0);
    expect(_effectiveOpacityFor(tester, find.text('Hakando')), 1.0);
    expect(
      _effectiveOpacityFor(
        tester,
        find.text('Memverifikasi sesi Anda...'),
      ),
      1.0,
    );

    // Simulasikan stall/delay startup 300ms: Splash masih tetap tampil & belum navigasi.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(HakandoLogo), findsOneWidget);
    expect(find.byType(LoginView), findsNothing);

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);
    expect(fakeAuth.verifyCallCount, 1);
  });

  testWidgets('Menampilkan logo utama dan status verifikasi pada Splash Screen',
      (WidgetTester tester) async {
    configureViewport(tester);
    final viewModel = SplashViewModel(
      authRepository: _FakeAuthRepository(
        const StartupSessionResult(status: StartupSessionStatus.unauthenticated),
      ),
      minimumDuration: const Duration(milliseconds: 500),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      _buildTestApp(SplashView(viewModel: viewModel)),
    );

    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(HakandoLogo), findsOneWidget);
    expect(find.text('Hakando'), findsOneWidget);
    expect(find.text('Petshop'), findsOneWidget);
    expect(
      find.text('Teman Setia Kebutuhan Hewan Kesayangan'),
      findsOneWidget,
    );
    expect(find.text('Memverifikasi sesi Anda...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  });

  testWidgets('Berpindah otomatis ke LoginView ketika verifikasi tidak terautentikasi',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeAuth = _FakeAuthRepository(
      const StartupSessionResult(status: StartupSessionStatus.unauthenticated),
    );
    final viewModel = SplashViewModel(
      authRepository: fakeAuth,
      minimumDuration: const Duration(milliseconds: 250),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      _buildTestApp(
        SplashView(
          viewModel: viewModel,
          transitionDuration: const Duration(milliseconds: 220),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(fakeAuth.verifyCallCount, 1);
    expect(find.byType(LoginView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Berpindah ke Beranda dalam mode offline saat verifikasi jaringan gagal',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeAuth = _FakeAuthRepository(
      const StartupSessionResult(
        status: StartupSessionStatus.authenticatedOffline,
        rememberMe: true,
        profile: UserProfile(
          name: 'Budi Cache',
          email: 'budi@example.com',
          membershipLabel: 'Sahabat Hakando',
          pets: [],
        ),
      ),
    );
    final viewModel = SplashViewModel(
      authRepository: fakeAuth,
      minimumDuration: const Duration(milliseconds: 200),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      _buildTestApp(
        SplashView(
          viewModel: viewModel,
          transitionDuration: const Duration(milliseconds: 180),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(fakeAuth.verifyCallCount, 1);
    expect(find.text('Halaman Beranda'), findsOneWidget);
    final homeArgs =
        ModalRoute.of(tester.element(find.text('Halaman Beranda')))
            ?.settings
            .arguments;
    expect(
      homeArgs,
      isA<HomeRouteArguments>().having((a) => a.fromSplash, 'fromSplash', isTrue),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'HakandoApp selalu memulai dari SplashView meskipun URL awal /login, /home, atau /profile',
      (WidgetTester tester) async {
    configureViewport(tester);

    for (final route in [AppRoutes.login, AppRoutes.home, AppRoutes.profile]) {
      tester.binding.platformDispatcher.defaultRouteNameTestValue = route;
      await tester.pumpWidget(const HakandoApp());
      await tester.pump();

      expect(find.byType(SplashView), findsOneWidget);
      expect(find.byType(LoginView), findsNothing);
      expect(_effectiveOpacityFor(tester, find.byType(HakandoLogo)), 1.0);

      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }

    tester.binding.platformDispatcher.clearDefaultRouteNameTestValue();
  });

  testWidgets(
      'HakandoApp mengarahkan ke LoginView dengan notice, mereset keranjang, dan menjaga guard saat 401',
      (WidgetTester tester) async {
    configureViewport(tester);
    final sessionBus = AuthSessionBus();
    final navigatorKey = GlobalKey<NavigatorState>();
    addTearDown(sessionBus.dispose);

    final sampleProduct = CatalogRepository.shared.getAllProducts().first;
    CatalogRepository.shared.addToCart(
      product: sampleProduct,
      variant: sampleProduct.variants.first,
    );
    expect(CatalogRepository.shared.cartCount, greaterThan(0));

    await tester.pumpWidget(
      HakandoApp(
        sessionBus: sessionBus,
        navigatorKey: navigatorKey,
      ),
    );
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    navigatorKey.currentState!.pushReplacementNamed(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(LoginView), findsNothing);

    const expiredMessage =
        'Sesi login Anda telah berakhir. Silakan masuk kembali.';
    sessionBus.notifySessionExpired(expiredMessage);
    sessionBus.notifySessionExpired('Pesan duplikat yang harus diabaikan');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
    expect(find.text(expiredMessage), findsOneWidget);
    expect(find.text('Pesan duplikat yang harus diabaikan'), findsNothing);
    expect(CatalogRepository.shared.cartCount, 0);
    expect(navigatorKey.currentState?.canPop(), isFalse);
    expect(tester.takeException(), isNull);

    // Pastikan guard direset setelah redirect sehingga 401 berikutnya tetap tertangani.
    navigatorKey.currentState!.pushReplacementNamed(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);

    sessionBus.notifySessionExpired('Sesi berakhir lagi.');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.text('Sesi berakhir lagi.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    // Memastikan StreamSubscription sudah dibatalkan saat HakandoApp di-dispose.
    sessionBus.notifySessionExpired('Setelah dispose');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('Default minimumDuration adalah 1000ms dan resolve selalu memverifikasi ke repository',
      () async {
    final defaultAuth = _FakeAuthRepository(
      const StartupSessionResult(status: StartupSessionStatus.unauthenticated),
    );
    final defaultVm = SplashViewModel(authRepository: defaultAuth);
    expect(defaultVm.minimumDuration, const Duration(milliseconds: 1000));
    defaultVm.dispose();

    final onlineAuth = _FakeAuthRepository(
      const StartupSessionResult(
        status: StartupSessionStatus.authenticatedOnline,
        rememberMe: true,
      ),
    );
    final viewModel = SplashViewModel(
      authRepository: onlineAuth,
      minimumDuration: const Duration(milliseconds: 40),
    );

    final resolved = await viewModel.resolveNextRoute();
    expect(onlineAuth.verifyCallCount, 1);
    expect(resolved, AppRoutes.home);
    expect(viewModel.statusMessage, 'Sesi aktif. Menyiapkan beranda...');
    viewModel.dispose();

    final offlineAuth = _FakeAuthRepository(
      const StartupSessionResult(
        status: StartupSessionStatus.authenticatedOffline,
        rememberMe: true,
      ),
    );
    final offlineVm = SplashViewModel(
      authRepository: offlineAuth,
      minimumDuration: const Duration(milliseconds: 40),
    );

    final resolvedOffline = await offlineVm.resolveNextRoute();
    expect(resolvedOffline, AppRoutes.home);
    expect(
      offlineVm.statusMessage,
      'Mode offline aktif. Memuat beranda...',
    );
    offlineVm.dispose();

    final adminAuth = _FakeAuthRepository(
      const StartupSessionResult(
        status: StartupSessionStatus.authenticatedOnline,
        profile: UserProfile(
          name: 'Admin Hakando',
          email: 'admin@hakando.id',
          role: 'admin',
          membershipLabel: 'Admin Toko',
          pets: [],
        ),
      ),
    );
    final adminVm = SplashViewModel(
      authRepository: adminAuth,
      minimumDuration: const Duration(milliseconds: 40),
    );

    final resolvedAdmin = await adminVm.resolveNextRoute();
    expect(resolvedAdmin, AppRoutes.adminHome);
    adminVm.dispose();
  });

  testWidgets('Aman pada skala teks 2.0x, reduce motion, dan pedoman aksesibilitas',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final viewModel = SplashViewModel(
        authRepository: _FakeAuthRepository(
          const StartupSessionResult(
            status: StartupSessionStatus.unauthenticated,
          ),
        ),
        minimumDuration: const Duration(milliseconds: 200),
      );
      addTearDown(viewModel.dispose);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(2.0),
            disableAnimations: true,
          ),
          child: _buildTestApp(SplashView(viewModel: viewModel)),
        ),
      );

      await tester.pump();
      expect(find.byType(HakandoLogo), findsOneWidget);
      expect(tester.takeException(), isNull);

      final titleSemantics = tester.getSemantics(find.text('Hakando'));
      expect(titleSemantics.flagsCollection.isHeader, isTrue);

      final liveSemantics = tester.getSemantics(
        find.bySemanticsLabel('Memverifikasi sesi Anda...'),
      );
      expect(liveSemantics.flagsCollection.isLiveRegion, isTrue);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    } finally {
      semanticsHandle.dispose();
    }
  });
}
