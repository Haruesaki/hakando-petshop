import '../services/api_config.dart';
import 'api_parsing.dart';

ProductCategorySummaryDto? _parseOptionalCategorySummary(dynamic raw) {
  if (raw is! Map) return null;
  return ProductCategorySummaryDto.fromJson(Map<String, dynamic>.from(raw));
}

/// Ringkasan kategori yang disematkan pada entitas atau daftar produk.
class ProductCategorySummaryDto {
  const ProductCategorySummaryDto({
    required this.id,
    required this.name,
    required this.slug,
  });

  final int id;
  final String name;
  final String slug;

  /// Mem-parsing ringkasan kategori dari JSON objek langsung atau wrapper `data`.
  factory ProductCategorySummaryDto.fromJson(Map<String, dynamic> json) {
    final map = unwrapDataMap(json);

    return ProductCategorySummaryDto(
      id: parseApiInt(map['id']) ?? 0,
      name: pickNonEmptyString([map['name']]) ?? '',
      slug: pickNonEmptyString([map['slug']]) ?? '',
    );
  }
}

/// DTO untuk satu entitas produk pada Mola Store API.
class ProductDto {
  const ProductDto({
    required this.id,
    this.category,
    required this.name,
    required this.slug,
    required this.sku,
    this.description,
    required this.price,
    this.stock = 0,
    this.weight,
    this.image,
    this.imageUrl,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final ProductCategorySummaryDto? category;
  final String name;
  final String slug;
  final String sku;
  final String? description;
  final double price;
  final int stock;
  final double? weight;
  final String? image;
  final String? imageUrl;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Harga produk dalam bilangan bulat hasil pembulatan terdekat.
  int get priceInt => price.round();

  /// Mem-parsing JSON produk baik dari elemen list maupun wrapper `data`.
  factory ProductDto.fromJson(Map<String, dynamic> json) {
    final unwrapped = unwrapDataMap(json);
    final rawProduct = unwrapped['product'];
    final map = (!unwrapped.containsKey('id') && rawProduct is Map)
        ? Map<String, dynamic>.from(rawProduct)
        : unwrapped;

    final rawImageRef = pickNonEmptyString([map['image_url'], map['image']]);

    return ProductDto(
      id: parseApiInt(map['id']) ?? 0,
      category: _parseOptionalCategorySummary(map['category']),
      name: pickNonEmptyString([map['name']]) ?? '',
      slug: pickNonEmptyString([map['slug']]) ?? '',
      sku: pickNonEmptyString([map['sku']]) ?? '',
      description: pickNonEmptyString([map['description']]),
      price: parseApiDouble(map['price']) ?? 0.0,
      stock: parseApiInt(map['stock']) ?? 0,
      weight: parseApiDouble(map['weight']),
      image: pickNonEmptyString([map['image']]),
      imageUrl: ApiConfig.resolveStorageUrl(rawImageRef),
      isActive: parseApiBool(map['is_active'] ?? map['isActive']) ?? true,
      createdAt: parseApiDateTime(map['created_at'] ?? map['createdAt']),
      updatedAt: parseApiDateTime(map['updated_at'] ?? map['updatedAt']),
    );
  }
}

/// DTO daftar produk terpaginasi dari endpoint katalog, pencarian, atau kategori.
class PaginatedProductsDto {
  const PaginatedProductsDto({
    required this.items,
    required this.pagination,
    this.keyword,
    this.category,
  });

  final List<ProductDto> items;
  final PaginationDto pagination;
  final String? keyword;
  final ProductCategorySummaryDto? category;

  /// Mem-parsing respons daftar produk beserta paginasi dan konteks opsional.
  factory PaginatedProductsDto.fromJson(Map<String, dynamic> json) {
    final rawItems = _extractProductList(json);
    final metaMap =
        json['meta'] is Map ? Map<String, dynamic>.from(json['meta'] as Map) : null;
    final dataMap =
        json['data'] is Map ? Map<String, dynamic>.from(json['data'] as Map) : null;

    return PaginatedProductsDto(
      items: rawItems.map(ProductDto.fromJson).toList(),
      pagination: PaginationDto.fromJson(json),
      keyword: pickNonEmptyString([
        json['keyword'],
        metaMap?['keyword'],
        dataMap?['keyword'],
      ]),
      category: _parseOptionalCategorySummary(
        json['category'] ?? metaMap?['category'] ?? dataMap?['category'],
      ),
    );
  }

  /// Menyaring produk berdasarkan awalan `sku` dan/atau `category?.slug` secara case-insensitive.
  List<ProductDto> filterByPrefix({
    String? skuPrefix,
    String? categorySlugPrefix,
  }) {
    final normalizedSku = skuPrefix?.trim().toLowerCase();
    final normalizedCategorySlug = categorySlugPrefix?.trim().toLowerCase();
    final hasSkuFilter = normalizedSku != null && normalizedSku.isNotEmpty;
    final hasCategoryFilter =
        normalizedCategorySlug != null && normalizedCategorySlug.isNotEmpty;

    if (!hasSkuFilter && !hasCategoryFilter) {
      return List<ProductDto>.of(items);
    }

    return items.where((product) {
      if (hasSkuFilter &&
          !product.sku.trim().toLowerCase().startsWith(normalizedSku)) {
        return false;
      }
      if (hasCategoryFilter) {
        final categorySlug = product.category?.slug.trim().toLowerCase() ?? '';
        if (!categorySlug.startsWith(normalizedCategorySlug)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  static List<Map<String, dynamic>> _extractProductList(
    Map<String, dynamic> json,
  ) {
    if (json['data'] is List) {
      return extractDataList(json);
    }

    final unwrapped = unwrapDataMap(json);
    final candidate =
        unwrapped['products'] ?? unwrapped['items'] ?? unwrapped['data'];
    if (candidate is! List) {
      return <Map<String, dynamic>>[];
    }

    return <Map<String, dynamic>>[
      for (final item in candidate)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }
}
