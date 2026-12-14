import '../services/api_config.dart';
import 'api_parsing.dart';

/// DTO untuk satu entitas kategori produk pada Mola Store API.
class CategoryDto {
  const CategoryDto({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.image,
    this.imageUrl,
    this.isActive = true,
    this.productsCount,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? image;
  final String? imageUrl;
  final bool isActive;
  final int? productsCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Mem-parsing JSON kategori baik dari elemen list maupun wrapper `data`.
  factory CategoryDto.fromJson(Map<String, dynamic> json) {
    final unwrapped = unwrapDataMap(json);
    final rawCategory = unwrapped['category'];
    final map = (!unwrapped.containsKey('id') && rawCategory is Map)
        ? Map<String, dynamic>.from(rawCategory)
        : unwrapped;

    final rawImageRef = pickNonEmptyString([map['image_url'], map['image']]);

    return CategoryDto(
      id: parseApiInt(map['id']) ?? 0,
      name: pickNonEmptyString([map['name']]) ?? '',
      slug: pickNonEmptyString([map['slug']]) ?? '',
      description: pickNonEmptyString([map['description']]),
      image: pickNonEmptyString([map['image']]),
      imageUrl: ApiConfig.resolveStorageUrl(rawImageRef),
      isActive: parseApiBool(map['is_active'] ?? map['isActive']) ?? true,
      productsCount: parseApiInt(
        map['products_count'] ?? map['productsCount'],
      ),
      createdAt: parseApiDateTime(map['created_at'] ?? map['createdAt']),
      updatedAt: parseApiDateTime(map['updated_at'] ?? map['updatedAt']),
    );
  }
}

/// DTO daftar kategori terpaginasi dari endpoint `GET /categories`.
class PaginatedCategoriesDto {
  const PaginatedCategoriesDto({
    required this.items,
    required this.pagination,
  });

  final List<CategoryDto> items;
  final PaginationDto pagination;

  /// Mem-parsing respons daftar kategori beserta metadata paginasinya.
  factory PaginatedCategoriesDto.fromJson(Map<String, dynamic> json) {
    final rawItems = _extractCategoryList(json);

    return PaginatedCategoriesDto(
      items: rawItems.map(CategoryDto.fromJson).toList(),
      pagination: PaginationDto.fromJson(json),
    );
  }

  /// Menyaring kategori berdasarkan awalan `slug` secara case-insensitive.
  List<CategoryDto> filterBySlugPrefix(String? slugPrefix) {
    final normalized = slugPrefix?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) {
      return List<CategoryDto>.of(items);
    }

    return items
        .where((item) => item.slug.trim().toLowerCase().startsWith(normalized))
        .toList();
  }

  static List<Map<String, dynamic>> _extractCategoryList(
    Map<String, dynamic> json,
  ) {
    if (json['data'] is List) {
      return extractDataList(json);
    }

    final unwrapped = unwrapDataMap(json);
    final candidate =
        unwrapped['categories'] ?? unwrapped['items'] ?? unwrapped['data'];
    if (candidate is! List) {
      return <Map<String, dynamic>>[];
    }

    return <Map<String, dynamic>>[
      for (final item in candidate)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }
}
