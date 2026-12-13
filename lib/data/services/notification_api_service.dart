import '../models/api_parsing.dart';
import '../models/notification_dto.dart';
import 'api_client.dart';

/// Layanan API untuk mengelola notifikasi pengguna (`/notifications`).
class NotificationApiService {
  NotificationApiService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Mengambil daftar notifikasi berpaginasi dengan filter status baca opsional.
  Future<PaginatedNotificationsDto> getNotifications({
    bool? isRead,
    int? page,
  }) async {
    final queryParameters = <String, dynamic>{
      'is_read': ?isRead,
      'page': ?page,
    };

    final json = await _apiClient.get(
      '/notifications',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
      requiresAuth: true,
    );
    return PaginatedNotificationsDto.fromJson(json);
  }

  /// Mengambil detail satu notifikasi berdasarkan ID.
  Future<NotificationItemDto> getNotificationDetail(int id) async {
    final json = await _apiClient.get(
      '/notifications/$id',
      requiresAuth: true,
    );
    return NotificationItemDto.fromJson(json);
  }

  /// Menandai satu notifikasi sebagai sudah dibaca.
  Future<NotificationItemDto> markAsRead(int id) async {
    final json = await _apiClient.put(
      '/notifications/$id/read',
      requiresAuth: true,
    );
    return NotificationItemDto.fromJson(json);
  }

  /// Menandai seluruh notifikasi sebagai sudah dibaca dan mengembalikan sisa unread.
  Future<int> markAllAsRead() async {
    final json = await _apiClient.put(
      '/notifications/read-all',
      requiresAuth: true,
    );
    final data = unwrapDataMap(json);
    return parseApiInt(
          json['unread_count'] ??
              json['unreadCount'] ??
              data['unread_count'] ??
              data['unreadCount'],
        ) ??
        0;
  }

  /// Menghapus satu notifikasi berdasarkan ID.
  Future<void> deleteNotification(int id) async {
    await _apiClient.delete('/notifications/$id', requiresAuth: true);
  }

  /// Menghapus seluruh notifikasi pengguna.
  Future<void> deleteAllNotifications() async {
    await _apiClient.delete('/notifications', requiresAuth: true);
  }
}
