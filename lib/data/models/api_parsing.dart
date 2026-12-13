Map<String, dynamic> _toStringDynamicMap(Map<dynamic, dynamic> map) {
  if (map is Map<String, dynamic>) return map;
  return <String, dynamic>{
    for (final entry in map.entries) entry.key.toString(): entry.value,
  };
}

/// Mengambil objek `json['data']` apabila berbentuk Map, atau mengembalikan `json` sendiri.
Map<String, dynamic> unwrapDataMap(Map<String, dynamic> json) {
  final data = json['data'];
  if (data is Map) {
    return _toStringDynamicMap(data);
  }
  return json;
}

/// Mengambil daftar objek dari `json['data']` dan mengonversi tiap item Map ke `Map<String, dynamic>`.
List<Map<String, dynamic>> extractDataList(Map<String, dynamic> json) {
  final data = json['data'];
  if (data is! List) return <Map<String, dynamic>>[];

  return <Map<String, dynamic>>[
    for (final item in data)
      if (item is Map) _toStringDynamicMap(item),
  ];
}

/// Mengembalikan string pertama yang tidak null dan tidak kosong setelah di-trim.
String? pickNonEmptyString(List<dynamic> candidates) {
  for (final value in candidates) {
    if (value == null) continue;
    final text = value.toString().trim();
    if (text.isNotEmpty) {
      return text;
    }
  }
  return null;
}

/// Mengonversi nilai dinamis (`int`, `num`, atau `String` angka termasuk desimal) menjadi `int`.
int? parseApiInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) {
    return value.isFinite ? value.toInt() : null;
  }
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final direct = int.tryParse(trimmed);
    if (direct != null) return direct;
    final asDouble = double.tryParse(trimmed);
    if (asDouble != null && asDouble.isFinite) {
      return asDouble.toInt();
    }
  }
  return null;
}

/// Mengonversi nilai dinamis (`num` atau `String` angka) menjadi `double`.
double? parseApiDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value.isFinite ? value : null;
  if (value is num) return value.toDouble();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed != null && parsed.isFinite) {
      return parsed;
    }
  }
  return null;
}

/// Mengonversi nilai dinamis (`bool`, `1`/`0`, atau `String` `'true'`/`'false'`/`'1'`/`'0'`) menjadi `bool`.
bool? parseApiBool(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is num) {
    if (value == 1) return true;
    if (value == 0) return false;
    return null;
  }
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'true':
      case '1':
        return true;
      case 'false':
      case '0':
        return false;
    }
  }
  return null;
}

/// Mengonversi nilai `DateTime` atau `String` tanggal menjadi `DateTime` secara aman.
DateTime? parseApiDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return DateTime.tryParse(trimmed);
  }
  return null;
}

/// DTO informasi paginasi dari respons API (langsung maupun melalui wrapper `pagination`/`meta`).
class PaginationDto {
  const PaginationDto({
    this.currentPage = 1,
    this.perPage = 10,
    this.total = 0,
    this.lastPage = 1,
  });

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  /// Menandakan apakah masih tersedia halaman berikutnya.
  bool get hasNextPage => currentPage < lastPage;

  /// Mem-parsing JSON paginasi langsung maupun wrapper `json['pagination']` / `json['meta']`.
  factory PaginationDto.fromJson(Map<String, dynamic> json) {
    final source = _resolvePaginationSource(json);

    final currentPage =
        parseApiInt(source['current_page'] ?? source['currentPage']) ?? 1;
    final perPage =
        parseApiInt(source['per_page'] ?? source['perPage']) ?? 10;
    final total = parseApiInt(source['total']) ?? 0;
    final lastPage =
        parseApiInt(source['last_page'] ?? source['lastPage']) ?? 1;

    return PaginationDto(
      currentPage: currentPage < 1 ? 1 : currentPage,
      perPage: perPage < 1 ? 10 : perPage,
      total: total < 0 ? 0 : total,
      lastPage: lastPage < 1 ? 1 : lastPage,
    );
  }

  static Map<String, dynamic> _resolvePaginationSource(
    Map<String, dynamic> json,
  ) {
    final pagination = json['pagination'];
    if (pagination is Map) {
      return _toStringDynamicMap(pagination);
    }

    final meta = json['meta'];
    if (meta is Map) {
      final metaMap = _toStringDynamicMap(meta);
      final nested = metaMap['pagination'];
      if (nested is Map) {
        return _toStringDynamicMap(nested);
      }
      return metaMap;
    }

    final data = json['data'];
    if (data is Map) {
      final dataMap = _toStringDynamicMap(data);
      if (dataMap['pagination'] is Map) {
        return _toStringDynamicMap(dataMap['pagination'] as Map);
      }
      if (dataMap['meta'] is Map) {
        return _toStringDynamicMap(dataMap['meta'] as Map);
      }
      if (dataMap.containsKey('current_page') ||
          dataMap.containsKey('currentPage')) {
        return dataMap;
      }
    }

    return json;
  }
}
