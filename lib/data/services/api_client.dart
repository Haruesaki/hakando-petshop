import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'token_storage_service.dart';

typedef JsonMap = Map<String, dynamic>;
typedef HeaderMap = Map<String, String>;

/// Exception khusus untuk error komunikasi atau validasi dari REST API.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Client HTTP terpusat untuk seluruh request ke Mola Store REST API.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    TokenStorageService? tokenStorage,
    String? baseUrl,
    String? apiKey,
  })  : _httpClient = httpClient ?? http.Client(),
        _tokenStorage = tokenStorage ?? TokenStorageService(),
        _baseUrl = baseUrl ?? ApiConfig.normalizedBaseUrl,
        _apiKey = apiKey ?? ApiConfig.apiKey;

  final http.Client _httpClient;
  final TokenStorageService _tokenStorage;
  final String _baseUrl;
  final String _apiKey;

  Future<JsonMap> get(
    String path, {
    bool requiresAuth = false,
  }) async {
    return _send(
      () async => _httpClient.get(
        _buildUri(path),
        headers: await _buildHeaders(requiresAuth: requiresAuth),
      ),
    );
  }

  Future<JsonMap> post(
    String path, {
    JsonMap? body,
    bool requiresAuth = false,
  }) async {
    return _send(
      () async => _httpClient.post(
        _buildUri(path),
        headers: await _buildHeaders(requiresAuth: requiresAuth),
        body: body != null ? jsonEncode(body) : null,
      ),
    );
  }

  Future<JsonMap> put(
    String path, {
    JsonMap? body,
    bool requiresAuth = false,
  }) async {
    return _send(
      () async => _httpClient.put(
        _buildUri(path),
        headers: await _buildHeaders(requiresAuth: requiresAuth),
        body: body != null ? jsonEncode(body) : null,
      ),
    );
  }

  Uri _buildUri(String path) {
    if (_baseUrl.trim().isEmpty || _apiKey.trim().isEmpty) {
      ApiConfig.ensureConfigured();
    }
    return Uri.parse('$_baseUrl$path');
  }

  Future<HeaderMap> _buildHeaders({required bool requiresAuth}) async {
    if (_baseUrl.trim().isEmpty || _apiKey.trim().isEmpty) {
      ApiConfig.ensureConfigured();
    }

    if (!requiresAuth) {
      return ApiConfig.defaultHeaders(apiKeyOverride: _apiKey);
    }

    final token = await _tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
        statusCode: 401,
      );
    }
    return ApiConfig.defaultHeaders(token: token, apiKeyOverride: _apiKey);
  }

  Future<JsonMap> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request().timeout(const Duration(seconds: 20));
      final decoded = _decodeBody(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      throw ApiException(
        _extractErrorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        isNetworkError: true,
      );
    } on TimeoutException {
      throw const ApiException(
        'Waktu koneksi habis. Silakan coba beberapa saat lagi.',
        isNetworkError: true,
      );
    } on http.ClientException {
      throw const ApiException(
        'Koneksi ke server terputus. Periksa jaringan Anda.',
        isNetworkError: true,
      );
    } catch (e) {
      throw ApiException('Terjadi kesalahan tak terduga: $e');
    }
  }

  JsonMap _decodeBody(String rawBody) {
    if (rawBody.trim().isEmpty) return <String, dynamic>{};
    final parsed = jsonDecode(rawBody);
    if (parsed is JsonMap) return parsed;
    return {'data': parsed};
  }

  String _extractErrorMessage(JsonMap body, int statusCode) {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final firstValue = errors.values.first;
      if (firstValue is List && firstValue.isNotEmpty) {
        return firstValue.first.toString();
      }
      return firstValue.toString();
    }

    final message = body['message'] ?? body['error'];
    if (message != null && message.toString().trim().isNotEmpty) {
      return message.toString();
    }

    if (statusCode == 401) {
      return 'Email atau kata sandi salah, atau sesi telah berakhir.';
    }
    return 'Permintaan gagal dengan kode status $statusCode.';
  }
}