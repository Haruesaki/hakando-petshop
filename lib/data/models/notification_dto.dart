import 'api_parsing.dart';

/// DTO satu item notifikasi pengguna dari endpoint `/notifications`.
class NotificationItemDto {
  const NotificationItemDto({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    this.isRead = false,
    this.readAt,
    this.createdAt,
  });

  final int id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  factory NotificationItemDto.fromJson(Map<String, dynamic> json) {
    final data = unwrapDataMap(json);
    final readAt = parseApiDateTime(data['read_at'] ?? data['readAt']);

    return NotificationItemDto(
      id: parseApiInt(data['id']) ?? 0,
      title: pickNonEmptyString([data['title']]) ?? '',
      message: pickNonEmptyString([data['message'], data['body']]) ?? '',
      type: pickNonEmptyString([data['type']]) ?? '',
      isRead:
          parseApiBool(data['is_read'] ?? data['isRead']) ?? (readAt != null),
      readAt: readAt,
      createdAt: parseApiDateTime(data['created_at'] ?? data['createdAt']),
    );
  }
}

/// DTO daftar notifikasi berpaginasi beserta jumlah notifikasi belum dibaca.
class PaginatedNotificationsDto {
  const PaginatedNotificationsDto({
    required this.unreadCount,
    required this.items,
    required this.pagination,
  });

  final int unreadCount;
  final List<NotificationItemDto> items;
  final PaginationDto pagination;

  factory PaginatedNotificationsDto.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'] is List
        ? extractDataList(json)
        : extractDataList(unwrapDataMap(json));

    final meta = json['meta'];
    final pagination = json['pagination'];
    final dataMap = json['data'] is Map ? unwrapDataMap(json) : null;

    final unreadCount = parseApiInt(
          json['unread_count'] ??
              json['unreadCount'] ??
              (meta is Map
                  ? meta['unread_count'] ?? meta['unreadCount']
                  : null) ??
              (pagination is Map
                  ? pagination['unread_count'] ?? pagination['unreadCount']
                  : null) ??
              (dataMap?['unread_count'] ?? dataMap?['unreadCount']),
        ) ??
        0;

    return PaginatedNotificationsDto(
      unreadCount: unreadCount < 0 ? 0 : unreadCount,
      items: [
        for (final item in rawList) NotificationItemDto.fromJson(item),
      ],
      pagination: PaginationDto.fromJson(json),
    );
  }
}
