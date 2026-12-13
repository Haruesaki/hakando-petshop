import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_session_bus.dart';
import 'token_storage_service.dart';

typedef JsonMap = Map<String, dynamic>;
typedef HeaderMap = Map<String, String>;
typedef QueryMap = Map<String, dynamic>;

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
    AuthSessionBus? sessionBus,
    this._onUnauthorized,
    String? baseUrl,
    String? apiKey,
  })  : _httpClient = httpClient ?? http.Client(),
        _tokenStorage = tokenStorage ?? TokenStorageService(),
        _sessionBus = sessionBus ?? AuthSessionBus.shared,
        _baseUrl = baseUrl ?? ApiConfig.normalizedBaseUrl,
        _apiKey = apiKey ?? ApiConfig.apiKey;

  final http.Client _httpClient;
  final TokenStorageService _tokenStorage;
  final AuthSessionBus _sessionBus;
  final void Function(String message)? _onUnauthorized;
  final String _baseUrl;
  final String _apiKey;

  Future<JsonMap> get(
    String path, {
    QueryMap? queryParameters,
    bool requiresAuth = false,
  }) async {
    return _send(
      () async => _httpClient.get(
        _buildUri(path, queryParameters: queryParameters),
        headers: await _buildHeaders(requiresAuth: requiresAuth),
      ),
      requiresAuth: requiresAuth,
    );
  }

  Future<JsonMap> post(
    String path, {
    JsonMap? body,
    QueryMap? queryParameters,
    bool requiresAuth = false,
  }) async {
    return _send(
      () async => _httpClient.post(
        _buildUri(path, queryParameters: queryParameters),
        headers: await _buildHeaders(requiresAuth: requiresAuth),
        body: body != null ? jsonEncode(body) : null,
      ),
      requiresAuth: requiresAuth,
    );
  }

  Future<JsonMap> put(
    String path, {
    JsonMap? body,
    QueryMap? queryParameters,
    bool requiresAuth = false,
  }) async {
    return _send(
      () async => _httpClient.put(
        _buildUri(path, queryParameters: queryParameters),
        headers: await _buildHeaders(requiresAuth: requiresAuth),
        body: body != null ? jsonEncode(body) : null,
      ),
      requiresAuth: requiresAuth,
    );
  }

  Future<JsonMap> delete(
    String path, {
    JsonMap? body,
    QueryMap? queryParameters,
    bool requiresAuth = false,
  }) async {
    return _send(
      () async => _httpClient.delete(
        _buildUri(path, queryParameters: queryParameters),
        headers: await _buildHeaders(requiresAuth: requiresAuth),
        body: body != null ? jsonEncode(body) : null,
      ),
      requiresAuth: requiresAuth,
    );
  }

  /// Mengirim request multipart/form-data (opsional menyertakan berkas dari bytes atau path).
  Future<JsonMap> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    QueryMap? queryParameters,
    String? fileField,
    String? filePath,
    List<int>? fileBytes,
    String? filename,
    bool requiresAuth = false,
  }) {
    return _sendMultipart(
      'POST',
      path,
      fields: fields,
      queryParameters: queryParameters,
      fileField: fileField,
      filePath: filePath,
      fileBytes: fileBytes,
      filename: filename,
      requiresAuth: requiresAuth,
    );
  }

  /// Mengirim request PUT multipart/form-data (opsional menyertakan berkas dari bytes atau path).
  Future<JsonMap> putMultipart(
    String path, {
    Map<String, String> fields = const {},
    QueryMap? queryParameters,
    String? fileField,
    String? filePath,
    List<int>? fileBytes,
    String? filename,
    bool requiresAuth = false,
  }) {
    return _sendMultipart(
      'PUT',
      path,
      fields: fields,
      queryParameters: queryParameters,
      fileField: fileField,
      filePath: filePath,
      fileBytes: fileBytes,
      filename: filename,
      requiresAuth: requiresAuth,
    );
  }

  Future<JsonMap> _sendMultipart(
    String method,
    String path, {
    Map<String, String> fields = const {},
    QueryMap? queryParameters,
    String? fileField,
    String? filePath,
    List<int>? fileBytes,
    String? filename,
    bool requiresAuth = false,
  }) async {
    return _send(() async {
      final request = http.MultipartRequest(
        method,
        _buildUri(path, queryParameters: queryParameters),
      );
      final headers = await _buildHeaders(
        requiresAuth: requiresAuth,
        includeJsonContentType: false,
      );
      request.headers.addAll(headers);
      request.fields.addAll(fields);

      if (fileField != null && fileField.trim().isNotEmpty) {
        if (fileBytes != null) {
          request.files.add(
            http.MultipartFile.fromBytes(
              fileField,
              fileBytes,
              filename: filename ?? 'upload.bin',
            ),
          );
        } else if (filePath != null && filePath.trim().isNotEmpty) {
          request.files.add(
            await http.MultipartFile.fromPath(
              fileField,
              filePath,
              filename: filename,
            ),
          );
        }
      }

      final streamed = await _httpClient.send(request);
      return http.Response.fromStream(streamed);
    }, requiresAuth: requiresAuth);
  }

  Uri _buildUri(String path, {QueryMap? queryParameters}) {
    if (_baseUrl.trim().isEmpty || _apiKey.trim().isEmpty) {
      ApiConfig.ensureConfigured();
    }
    final uri = Uri.parse('$_baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }

    final mergedQuery = <String, String>{
      ...uri.queryParameters,
    };
    for (final entry in queryParameters.entries) {
      if (entry.value != null) {
        mergedQuery[entry.key] = entry.value.toString();
      }
    }

    if (mergedQuery.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: mergedQuery);
  }

  Future<HeaderMap> _buildHeaders({
    required bool requiresAuth,
    bool includeJsonContentType = true,
  }) async {
    if (_baseUrl.trim().isEmpty || _apiKey.trim().isEmpty) {
      ApiConfig.ensureConfigured();
    }

    if (!requiresAuth) {
      return ApiConfig.defaultHeaders(
        apiKeyOverride: _apiKey,
        includeJsonContentType: includeJsonContentType,
      );
    }

    final token = await _tokenStorage.getToken();
    if (token == null || token.trim().isEmpty) {
      const message = 'Sesi login tidak ditemukan. Silakan masuk kembali.';
      await _notifyUnauthorized(message, clearToken: true);
      throw const ApiException(
        message,
        statusCode: 401,
      );
    }
    return ApiConfig.defaultHeaders(
      token: token,
      apiKeyOverride: _apiKey,
      includeJsonContentType: includeJsonContentType,
    );
  }

  Future<void> _notifyUnauthorized(
    String message, {
    bool clearToken = true,
  }) async {
    if (clearToken) {
      try {
        await _tokenStorage.clearToken();
      } catch (_) {
        // Tetap lanjutkan notifikasi sesi berakhir meski storage gagal dibersihkan.
      }
    }
    _sessionBus.notifySessionExpired(message);
    _onUnauthorized?.call(message);
  }

  Future<JsonMap> _send(
    Future<http.Response> Function() request, {
    bool requiresAuth = false,
  }) async {
    try {
      final response = await request().timeout(const Duration(seconds: 20));
      final decoded = _decodeBody(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      final errorMessage = _extractErrorMessage(decoded, response.statusCode);
      if (response.statusCode == 401 && requiresAuth) {
        await _notifyUnauthorized(errorMessage, clearToken: true);
      }

      throw ApiException(
        errorMessage,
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