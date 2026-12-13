import 'package:flutter/foundation.dart';

import '../../../../app/app_routes.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../domain/models/startup_session_result.dart';

/// Mengelola proses verifikasi token startup secara paralel saat Splash tampil.
class SplashViewModel extends ChangeNotifier {
  SplashViewModel({
    AuthRepository? authRepository,
    this.minimumDuration = const Duration(milliseconds: 1000),
  }) : _authRepository = authRepository ?? AuthRepository();

  final AuthRepository _authRepository;

  /// Durasi tampil minimum setelah frame pertama digambar agar logo dan status
  /// sempat terbaca nyaman sebelum berpindah layar.
  final Duration minimumDuration;

  Future<StartupSessionResult>? _verificationFuture;

  bool _isResolving = false;
  bool get isResolving => _isResolving;

  StartupSessionResult? _sessionResult;
  StartupSessionResult? get sessionResult => _sessionResult;

  String _statusMessage = 'Memverifikasi sesi Anda...';
  String get statusMessage => _statusMessage;

  /// Memicu verifikasi token ke backend sedini mungkin (idempoten).
  void beginBackendVerification() {
    _verificationFuture ??= _verifySafely();
  }

  /// Menunggu durasi minimum tampil sekaligus menyelesaikan verifikasi backend.
  Future<String> resolveNextRoute() async {
    _isResolving = true;
    _statusMessage = 'Memverifikasi sesi Anda...';
    notifyListeners();

    beginBackendVerification();

    try {
      final results = await Future.wait<Object?>([
        Future<void>.delayed(minimumDuration),
        _verificationFuture!,
      ]);

      final sessionResult = results[1] as StartupSessionResult;
      _sessionResult = sessionResult;
      final isAdmin = sessionResult.profile?.isAdmin ?? false;

      switch (sessionResult.status) {
        case StartupSessionStatus.authenticatedOnline:
          _statusMessage = isAdmin
              ? 'Sesi admin aktif. Menyiapkan beranda toko...'
              : 'Sesi aktif. Menyiapkan profil...';
          return isAdmin ? AppRoutes.adminHome : AppRoutes.profile;
        case StartupSessionStatus.authenticatedOffline:
          _statusMessage = isAdmin
              ? 'Mode offline aktif. Memuat beranda admin...'
              : 'Mode offline aktif. Memuat profil...';
          return isAdmin ? AppRoutes.adminHome : AppRoutes.profile;
        case StartupSessionStatus.unauthenticated:
          _statusMessage = 'Mengarahkan ke halaman Masuk...';
          return AppRoutes.login;
      }
    } finally {
      _isResolving = false;
      notifyListeners();
    }
  }

  Future<StartupSessionResult> _verifySafely() async {
    try {
      return await _authRepository.verifyStartupSession();
    } catch (_) {
      return const StartupSessionResult(
        status: StartupSessionStatus.unauthenticated,
      );
    }
  }
}