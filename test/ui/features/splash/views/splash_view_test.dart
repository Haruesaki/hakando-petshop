import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:hakando/ui/core/widgets/hakando_logo.dart';
import 'package:hakando/ui/features/auth/views/login_view.dart';
import 'package:hakando/ui/features/splash/view_models/splash_view_model.dart';
import 'package:hakando/ui/features/splash/views/splash_view.dart';

class _FakeTokenStorageService extends TokenStorageService {
  _FakeTokenStorageService(this.token);

  final String? token;

  @override
  Future<String?> getToken() async => token;
}

MaterialApp _buildTestApp(Widget home) {
  return MaterialApp(
    home: home,
    routes: {
      AppRoutes.login: AppRoutes.routes[AppRoutes.login]!,
      AppRoutes.profile: AppRoutes.routes[AppRoutes.profile]!,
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

  testWidgets('Menampilkan logo utama dan elemen pendukung Splash Screen',
      (WidgetTester tester) async {
    configureViewport(tester);
    final viewModel = SplashViewModel(
      tokenStorage: _FakeTokenStorageService(null),
      minimumDuration: const Duration(milliseconds: 600),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      _buildTestApp(SplashView(viewModel: viewModel)),
    );

    await tester.pump(const Duration(milliseconds: 450));

    expect(find.byType(HakandoLogo), findsOneWidget);
    expect(find.text('Hakando'), findsOneWidget);
    expect(find.text('Petshop'), findsOneWidget);
    expect(
      find.text('Teman Setia Kebutuhan Hewan Kesayangan'),
      findsOneWidget,
    );
    expect(find.text('Menyiapkan pengalaman terbaik...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
  });

  testWidgets('Berpindah otomatis ke LoginView ketika token tidak tersedia',
      (WidgetTester tester) async {
    configureViewport(tester);
    final viewModel = SplashViewModel(
      tokenStorage: _FakeTokenStorageService(null),
      minimumDuration: const Duration(milliseconds: 300),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      _buildTestApp(
        SplashView(
          viewModel: viewModel,
          outroDuration: const Duration(milliseconds: 120),
          transitionDuration: const Duration(milliseconds: 240),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Default minimumDuration adalah 3800ms dan resolve rute sesuai token',
      () async {
    final defaultVm = SplashViewModel(
      tokenStorage: _FakeTokenStorageService(null),
    );
    expect(defaultVm.minimumDuration, const Duration(milliseconds: 3800));
    defaultVm.dispose();

    final viewModel = SplashViewModel(
      tokenStorage: _FakeTokenStorageService('sample-token-123'),
      minimumDuration: const Duration(milliseconds: 50),
    );

    final resolved = await viewModel.resolveNextRoute();
    expect(resolved, AppRoutes.profile);
    viewModel.dispose();
  });

  testWidgets('Aman pada skala teks 2.0x dan mode reduce motion tanpa overflow',
      (WidgetTester tester) async {
    configureViewport(tester);
    final viewModel = SplashViewModel(
      tokenStorage: _FakeTokenStorageService(null),
      minimumDuration: const Duration(milliseconds: 250),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          textScaler: TextScaler.linear(2.0),
          disableAnimations: true,
        ),
        child: _buildTestApp(SplashView(viewModel: viewModel)),
      ),
    );

    await tester.pump();
    expect(find.byType(HakandoLogo), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
  });
}
