import '../models/history_dto.dart';
import 'api_client.dart';

/// Layanan API untuk mengambil daftar dan detail riwayat aktivitas (`/histories`).
class HistoryApiService {
  HistoryApiService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Mengambil riwayat aktivitas pengguna dengan filter dan paginasi opsional.
  Future<PaginatedHistoriesDto> getHistories({
    String? activity,
    String? dateFrom,
    String? dateTo,
    int? page,
  }) async {
    final trimmedActivity = activity?.trim();
    final trimmedDateFrom = dateFrom?.trim();
    final trimmedDateTo = dateTo?.trim();
    final queryParameters = <String, dynamic>{
      if (trimmedActivity != null && trimmedActivity.isNotEmpty)
        'activity': trimmedActivity,
      if (trimmedDateFrom != null && trimmedDateFrom.isNotEmpty)
        'date_from': trimmedDateFrom,
      if (trimmedDateTo != null && trimmedDateTo.isNotEmpty)
        'date_to': trimmedDateTo,
      'page': ?page,
    };

    final json = await _apiClient.get(
      '/histories',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
      requiresAuth: true,
    );
    return PaginatedHistoriesDto.fromJson(json);
  }

  /// Mengambil detail satu riwayat aktivitas berdasarkan ID.
  Future<HistoryItemDto> getHistoryDetail(int id) async {
    final json = await _apiClient.get('/histories/$id', requiresAuth: true);
    return HistoryItemDto.fromJson(json);
  }
}
