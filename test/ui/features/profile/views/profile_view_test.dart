import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/models/auth_response.dart';
import 'package:hakando/data/repositories/auth_repository.dart';
import 'package:hakando/data/services/connectivity_service.dart';
import 'package:hakando/domain/models/startup_session_result.dart';
import 'package:hakando/domain/models/user_profile.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/features/profile/view_models/profile_view_model.dart';
import 'package:hakando/ui/features/profile/views/profile_view.dart';
import 'package:hakando/ui/features/profile/widgets/profile_offline_banner.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.nextResult);

  StartupSessionResult nextResult;
  int verifyCalls = 0;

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
    verifyCalls++;
    return nextResult;
  }

  @override
  Future<void> logout() async {}
}

class _FakeConnectivityService extends ConnectivityService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  void emitConnected(bool connected) {
    _controller.add(connected);
  }

  @override
  Future<bool> hasNetworkConnection() async => true;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  void dispose() {
    _controller.close();
  }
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

  const cachedProfile = UserProfile(
    name: 'Budi Santoso',
    email: 'budi@example.com',
    membershipLabel: 'Sahabat Hakando',
    pets: [PetItem(id: '1', name: 'Mochi', breed: 'Kucing Persia')],
  );

  testWidgets(
      'Mode offline menampilkan banner terbatas dan otomatis terbuka saat kembali online',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeAuth = _FakeAuthRepository(
      const StartupSessionResult(
        status: StartupSessionStatus.authenticatedOnline,
        profile: cachedProfile,
      ),
    );
    final fakeConnectivity = _FakeConnectivityService();
    addTearDown(fakeConnectivity.dispose);

    final viewModel = ProfileViewModel(
      initialProfile: cachedProfile,
      initialOffline: true,
      initialVerifiedOnline: false,
      authRepository: fakeAuth,
      connectivityService: fakeConnectivity,
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ProfileView(
          initialProfile: cachedProfile,
          initialOffline: true,
          viewModel: viewModel,
        ),
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Halaman Masuk')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mode Offline • Akses Terbatas'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(viewModel.hasFullAccess, isFalse);

    // Mencoba akses fitur saat offline akan tertahan oleh kunci akses.
    await tester.tap(find.text('+ Tambah'));
    await tester.pump();
    expect(find.text('Tambah Hewan Peliharaan'), findsNothing);

    // Saat koneksi kembali online, backend otomatis memverifikasi & membuka akses.
    fakeConnectivity.emitConnected(true);
    await tester.pumpAndSettle();

    expect(fakeAuth.verifyCalls, 1);
    expect(viewModel.hasFullAccess, isTrue);
    expect(find.text('Mode Offline • Akses Terbatas'), findsNothing);
    expect(find.text('Terverifikasi'), findsOneWidget);
  });

  testWidgets(
      'Mengarahkan kembali ke Login jika verifikasi ulang saat online gagal (401/expired)',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeAuth = _FakeAuthRepository(
      const StartupSessionResult(
        status: StartupSessionStatus.unauthenticated,
        message: 'Sesi 12 jam Anda telah berakhir. Silakan masuk kembali.',
      ),
    );
    final fakeConnectivity = _FakeConnectivityService();
    addTearDown(fakeConnectivity.dispose);

    final viewModel = ProfileViewModel(
      initialProfile: cachedProfile,
      initialOffline: true,
      initialVerifiedOnline: false,
      authRepository: fakeAuth,
      connectivityService: fakeConnectivity,
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ProfileView(
          initialProfile: cachedProfile,
          initialOffline: true,
          viewModel: viewModel,
        ),
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Halaman Masuk')),
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verifikasi Ulang'));
    await tester.pumpAndSettle();

    expect(find.text('Halaman Masuk'), findsOneWidget);
  });

  testWidgets('Profil terverifikasi aman pada text scale 2.0x dan memenuhi a11y guidelines',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      const manyPetsProfile = UserProfile(
        name: 'Budi Santoso',
        email: 'budi@example.com',
        membershipLabel: 'Sahabat Hakando',
        pets: [
          PetItem(id: '1', name: 'Mochi', breed: 'Kucing Persia'),
          PetItem(id: '2', name: 'Bobi', breed: 'Anjing Pudel'),
          PetItem(id: '3', name: 'Luna', breed: 'Kelinci Holland'),
        ],
      );
      final fakeAuth = _FakeAuthRepository(
        const StartupSessionResult(
          status: StartupSessionStatus.authenticatedOnline,
          profile: manyPetsProfile,
        ),
      );
      final fakeConnectivity = _FakeConnectivityService();
      addTearDown(fakeConnectivity.dispose);

      final viewModel = ProfileViewModel(
        initialProfile: manyPetsProfile,
        initialOffline: false,
        initialVerifiedOnline: true,
        authRepository: fakeAuth,
        connectivityService: fakeConnectivity,
      );
      addTearDown(viewModel.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProfileView(
            initialProfile: manyPetsProfile,
            initialOffline: false,
            initialVerifiedOnline: true,
            viewModel: viewModel,
          ),
        ),
      );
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
          child: MaterialApp(
            theme: AppTheme.light,
            home: ProfileView(
              initialProfile: manyPetsProfile,
              initialOffline: false,
              initialVerifiedOnline: true,
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Luna'), findsOneWidget);
      expect(find.text('Terverifikasi'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(tester.takeException(), isNull);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('Mode offline dan banner verifying memenuhi a11y contrast serta dialog tambah hewan memvalidasi inline',
      (WidgetTester tester) async {
    configureViewport(tester);
    final semanticsHandle = tester.ensureSemantics();
    try {
      final fakeAuth = _FakeAuthRepository(
        const StartupSessionResult(
          status: StartupSessionStatus.authenticatedOnline,
          profile: cachedProfile,
        ),
      );
      final fakeConnectivity = _FakeConnectivityService();
      addTearDown(fakeConnectivity.dispose);

      final viewModel = ProfileViewModel(
        initialProfile: cachedProfile,
        initialOffline: true,
        initialVerifiedOnline: false,
        authRepository: fakeAuth,
        connectivityService: fakeConnectivity,
      );
      addTearDown(viewModel.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProfileView(
            initialProfile: cachedProfile,
            initialOffline: true,
            viewModel: viewModel,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: ProfileOfflineBanner(
                isVerifying: true,
                onRetryTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      // Uji validasi inline pada dialog tambah hewan saat online.
      final onlineVm = ProfileViewModel(
        initialProfile: cachedProfile,
        initialOffline: false,
        initialVerifiedOnline: true,
        authRepository: fakeAuth,
        connectivityService: fakeConnectivity,
      );
      addTearDown(onlineVm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProfileView(
            initialProfile: cachedProfile,
            initialOffline: false,
            initialVerifiedOnline: true,
            viewModel: onlineVm,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Tambah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pump();

      expect(
        find.text('Nama hewan dan jenis/ras wajib diisi.'),
        findsOneWidget,
      );
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('Header Profil memakai aksi Chat dan menandai unread saat online',
      (WidgetTester tester) async {
    configureViewport(tester);
    final fakeAuth = _FakeAuthRepository(
      const StartupSessionResult(
        status: StartupSessionStatus.authenticatedOnline,
        profile: cachedProfile,
      ),
    );
    final fakeConnectivity = _FakeConnectivityService();
    addTearDown(fakeConnectivity.dispose);

    final viewModel = ProfileViewModel(
      initialProfile: cachedProfile,
      initialOffline: false,
      initialVerifiedOnline: true,
      authRepository: fakeAuth,
      connectivityService: fakeConnectivity,
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        home: ProfileView(
          initialProfile: cachedProfile,
          initialOffline: false,
          initialVerifiedOnline: true,
          viewModel: viewModel,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final chatButton = find.bySemanticsLabel('Chat, ada pesan belum dibaca');
    expect(chatButton, findsOneWidget);

    await tester.tap(chatButton);
    await tester.pumpAndSettle();

    expect(find.text('Pesan & Chat'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Chat'), findsOneWidget);
  });
}
