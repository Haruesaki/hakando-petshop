import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/models/user_profile.dart';

/// Metadata sesi autentikasi yang tersimpan di penyimpanan terenkripsi.
class AuthSessionRecord {
  const AuthSessionRecord({
    required this.token,
    required this.rememberMe,
    this.expiresAt,
  });

  final String token;
  final bool rememberMe;
  final DateTime? expiresAt;

  /// Mengembalikan `true` jika sesi tidak persisten dan melewati batas 12 jam.
  bool isExpiredAt(DateTime now) {
    if (rememberMe || expiresAt == null) return false;
    return !now.toUtc().isBefore(expiresAt!.toUtc());
  }
}

/// Layanan penyimpanan terenkripsi untuk Bearer Token, masa berlaku sesi,
/// serta cache profil terenkripsi via `flutter_secure_storage`.
class TokenStorageService {
  TokenStorageService({
    FlutterSecureStorage? storage,
    DateTime Function()? nowProvider,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _nowProvider = nowProvider ?? (() => DateTime.now().toUtc());

  static const String _tokenKey = 'hakando_auth_token';
  static const String _rememberMeKey = 'hakando_auth_remember_me';
  static const String _expiresAtKey = 'hakando_auth_expires_at';
  static const String _cachedProfileKey = 'hakando_cached_profile';

  /// Batas kedaluwarsa sesi ketika pengguna tidak mencentang "Ingat saya".
  static const Duration nonPersistentSessionDuration = Duration(hours: 12);

  final FlutterSecureStorage _storage;
  final DateTime Function() _nowProvider;

  DateTime currentTimeUtc() => _nowProvider().toUtc();

  Future<void> saveSession({
    required String token,
    required bool rememberMe,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(
      key: _rememberMeKey,
      value: rememberMe ? 'true' : 'false',
    );

    if (rememberMe) {
      await _storage.delete(key: _expiresAtKey);
    } else {
      final expiresAt = currentTimeUtc().add(nonPersistentSessionDuration);
      await _storage.write(
        key: _expiresAtKey,
        value: expiresAt.toIso8601String(),
      );
    }
  }

  /// Simpan token secara persisten (dipertahankan untuk kompatibilitas).
  Future<void> saveToken(String token) async {
    await saveSession(token: token, rememberMe: true);
  }

  Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  Future<AuthSessionRecord?> getSession() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.trim().isEmpty) {
      return null;
    }

    final rawRememberMe = await _storage.read(key: _rememberMeKey);
    final rememberMe = rawRememberMe == 'true';

    DateTime? expiresAt;
    if (!rememberMe) {
      final rawExpiresAt = await _storage.read(key: _expiresAtKey);
      if (rawExpiresAt != null && rawExpiresAt.trim().isNotEmpty) {
        expiresAt = DateTime.tryParse(rawExpiresAt)?.toUtc();
      }
    }

    return AuthSessionRecord(
      token: token,
      rememberMe: rememberMe,
      expiresAt: expiresAt,
    );
  }

  Future<bool> isSessionExpiredLocally() async {
    final session = await getSession();
    if (session == null) return false;
    return session.isExpiredAt(currentTimeUtc());
  }

  Future<void> saveCachedProfile(UserProfile profile) async {
    await _storage.write(
      key: _cachedProfileKey,
      value: jsonEncode(profile.toJson()),
    );
  }

  Future<UserProfile?> getCachedProfile() async {
    final raw = await _storage.read(key: _cachedProfileKey);
    if (raw == null || raw.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserProfile.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> clearToken() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _rememberMeKey);
    await _storage.delete(key: _expiresAtKey);
    await _storage.delete(key: _cachedProfileKey);
  }
}
