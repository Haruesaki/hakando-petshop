import 'user_profile.dart';

/// Status verifikasi sesi autentikasi ketika aplikasi dibuka atau diverifikasi ulang.
enum StartupSessionStatus {
  authenticatedOnline,
  authenticatedOffline,
  unauthenticated,
}

/// Hasil pengecekan sesi dari backend dan penyimpanan lokal.
class StartupSessionResult {
  const StartupSessionResult({
    required this.status,
    this.profile,
    this.message,
    this.rememberMe = false,
  });

  final StartupSessionStatus status;
  final UserProfile? profile;
  final String? message;
  final bool rememberMe;

  bool get isAuthenticated =>
      status == StartupSessionStatus.authenticatedOnline ||
      status == StartupSessionStatus.authenticatedOffline;

  bool get isOnlineVerified =>
      status == StartupSessionStatus.authenticatedOnline;

  bool get isOffline => status == StartupSessionStatus.authenticatedOffline;
}
