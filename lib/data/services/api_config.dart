import 'api_client.dart';

/// Konfigurasi endpoint REST API, storage publik, dan API key Hakando
/// yang disuntikkan melalui `--dart-define-from-file`.
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment('API_BASE_URL');
  static const String storageBaseUrl =
      String.fromEnvironment('STORAGE_BASE_URL');
  static const String apiKey = String.fromEnvironment('API_KEY');

  static bool get isConfigured =>
      normalizedBaseUrl.isNotEmpty && apiKey.trim().isNotEmpty;

  static String get normalizedBaseUrl => _stripTrailingSlash(baseUrl);

  /// Mengembalikan base URL storage efektif (dari STORAGE_BASE_URL atau origin API_BASE_URL).
  static String get effectiveStorageBaseUrl => resolveEffectiveStorageBase(
        storageBaseUrl: storageBaseUrl,
        apiBaseUrl: baseUrl,
      );

  /// Menghitung base URL storage dari nilai eksplisit atau fallback ke `<origin>/storage`.
  static String resolveEffectiveStorageBase({
    required String storageBaseUrl,
    required String apiBaseUrl,
  }) {
    final cleanStorage = _stripTrailingSlash(storageBaseUrl);
    if (cleanStorage.isNotEmpty) return cleanStorage;

    final cleanApi = _stripTrailingSlash(apiBaseUrl);
    if (cleanApi.isEmpty) return '';

    final uri = Uri.tryParse(cleanApi);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return '';
    return '${uri.origin}/storage';
  }

  /// Mengubah path relatif media/avatar menjadi URL lengkap berbasis konfigurasi server.
  static String? resolveStorageUrl(
    String? rawPath, {
    String? storageBaseOverride,
    String? apiBaseOverride,
  }) {
    if (rawPath == null || rawPath.trim().isEmpty) return null;
    final trimmed = rawPath.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    final cleanPath = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    final base = (storageBaseOverride != null || apiBaseOverride != null)
        ? resolveEffectiveStorageBase(
            storageBaseUrl: storageBaseOverride ?? '',
            apiBaseUrl: apiBaseOverride ?? '',
          )
        : effectiveStorageBaseUrl;

    if (base.isEmpty) return null;
    return '$base/$cleanPath';
  }

  static void ensureConfigured() {
    if (!isConfigured) {
      throw const ApiException(
        'Konfigurasi API belum dimuat. Jalankan aplikasi dengan --dart-define-from-file=env/dev.json.',
      );
    }
  }

  static Map<String, String> defaultHeaders({
    String? token,
    String? apiKeyOverride,
    bool includeJsonContentType = true,
  }) {
    final effectiveKey = (apiKeyOverride ?? apiKey).trim();
    return {
      'Accept': 'application/json',
      if (includeJsonContentType) 'Content-Type': 'application/json',
      if (effectiveKey.isNotEmpty) 'api-key': effectiveKey,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static String _stripTrailingSlash(String value) {
    var result = value.trim();
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }
}
