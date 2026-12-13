import 'api_parsing.dart';

/// DTO satu catatan riwayat aktivitas pengguna dari endpoint `/histories`.
class HistoryItemDto {
  const HistoryItemDto({
    required this.id,
    required this.activity,
    required this.description,
    this.metadata,
    this.receipt,
    this.createdAt,
  });

  final int id;
  final String activity;
  final String description;
  final Map<String, dynamic>? metadata;
  final String? receipt;
  final DateTime? createdAt;

  factory HistoryItemDto.fromJson(Map<String, dynamic> json) {
    final data = unwrapDataMap(json);
    final rawMetadata = data['metadata'];
    final parsedMetadata = rawMetadata is Map
        ? (rawMetadata is Map<String, dynamic>
            ? rawMetadata
            : Map<String, dynamic>.from(rawMetadata))
        : null;

    return HistoryItemDto(
      id: parseApiInt(data['id']) ?? 0,
      activity: pickNonEmptyString([data['activity']]) ?? '',
      description: pickNonEmptyString([data['description']]) ?? '',
      metadata: parsedMetadata,
      receipt: pickNonEmptyString([data['receipt']]),
      createdAt: parseApiDateTime(data['created_at'] ?? data['createdAt']),
    );
  }
}

/// DTO daftar riwayat aktivitas berpaginasi dari endpoint `GET /histories`.
class PaginatedHistoriesDto {
  const PaginatedHistoriesDto({
    required this.items,
    required this.pagination,
  });

  final List<HistoryItemDto> items;
  final PaginationDto pagination;

  factory PaginatedHistoriesDto.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'] is List
        ? extractDataList(json)
        : extractDataList(unwrapDataMap(json));

    return PaginatedHistoriesDto(
      items: [
        for (final item in rawList) HistoryItemDto.fromJson(item),
      ],
      pagination: PaginationDto.fromJson(json),
    );
  }
}
