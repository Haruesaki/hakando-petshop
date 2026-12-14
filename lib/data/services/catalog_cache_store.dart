import '../models/category_dto.dart';
import '../models/product_dto.dart';

class _CacheEntry<T> {
  const _CacheEntry({
    required this.value,
    required this.expiresAt,
  });

  final T value;
  final DateTime expiresAt;
}

/// Penyimpanan cache in-memory ber-TTL untuk entitas kategori dan produk katalog.
class CatalogCacheStore {
  CatalogCacheStore({
    this.ttl = const Duration(minutes: 5),
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? DateTime.now;

  /// Durasi masa berlaku setiap entri cache sebelum dianggap kedaluwarsa.
  final Duration ttl;
  final DateTime Function() _nowProvider;

  final Map<String, _CacheEntry<PaginatedCategoriesDto>> _categoriesLists =
      <String, _CacheEntry<PaginatedCategoriesDto>>{};
  final Map<String, _CacheEntry<CategoryDto>> _categoryDetails =
      <String, _CacheEntry<CategoryDto>>{};
  final Map<String, _CacheEntry<PaginatedProductsDto>> _productsLists =
      <String, _CacheEntry<PaginatedProductsDto>>{};
  final Map<String, _CacheEntry<ProductDto>> _productDetails =
      <String, _CacheEntry<ProductDto>>{};

  List<Map<String, _CacheEntry<dynamic>>> get _allBuckets =>
      <Map<String, _CacheEntry<dynamic>>>[
        _categoriesLists,
        _categoryDetails,
        _productsLists,
        _productDetails,
      ];

  /// Mengambil daftar kategori terpaginasi dari cache jika masih dalam batas TTL.
  PaginatedCategoriesDto? getCategories(String key) =>
      _getEntry(_categoriesLists, key);

  /// Menyimpan daftar kategori terpaginasi ke cache dengan TTL aktif.
  void setCategories(String key, PaginatedCategoriesDto value) =>
      _putEntry(_categoriesLists, key, value);

  /// Mengambil detail kategori dari cache jika masih dalam batas TTL.
  CategoryDto? getCategoryDetail(String key) =>
      _getEntry(_categoryDetails, key);

  /// Menyimpan detail kategori ke cache dengan TTL aktif.
  void setCategoryDetail(String key, CategoryDto value) =>
      _putEntry(_categoryDetails, key, value);

  /// Mengambil daftar produk terpaginasi dari cache jika masih dalam batas TTL.
  PaginatedProductsDto? getProducts(String key) =>
      _getEntry(_productsLists, key);

  /// Menyimpan daftar produk terpaginasi ke cache dengan TTL aktif.
  void setProducts(String key, PaginatedProductsDto value) =>
      _putEntry(_productsLists, key, value);

  /// Mengambil detail produk dari cache jika masih dalam batas TTL.
  ProductDto? getProductDetail(String key) =>
      _getEntry(_productDetails, key);

  /// Menyimpan detail produk ke cache dengan TTL aktif.
  void setProductDetail(String key, ProductDto value) =>
      _putEntry(_productDetails, key, value);

  /// Menghapus seluruh entri cache kategori (daftar dan detail).
  void invalidateCategories() {
    _categoriesLists.clear();
    _categoryDetails.clear();
  }

  /// Menghapus seluruh entri cache produk (daftar dan detail).
  void invalidateProducts() {
    _productsLists.clear();
    _productDetails.clear();
  }

  /// Menghapus seluruh entri cache kategori maupun produk.
  void invalidateAll() {
    invalidateCategories();
    invalidateProducts();
  }

  /// Jumlah entri cache aktif yang belum melewati batas kedaluwarsa.
  int get activeEntryCount {
    final now = _nowProvider();
    var total = 0;
    for (final bucket in _allBuckets) {
      _pruneExpired(bucket, now);
      total += bucket.length;
    }
    return total;
  }

  T? _getEntry<T>(Map<String, _CacheEntry<T>> bucket, String key) {
    final entry = bucket[key];
    if (entry == null) {
      return null;
    }

    final now = _nowProvider();
    if (!now.isBefore(entry.expiresAt)) {
      bucket.remove(key);
      return null;
    }
    return entry.value;
  }

  void _putEntry<T>(Map<String, _CacheEntry<T>> bucket, String key, T value) {
    final now = _nowProvider();
    bucket[key] = _CacheEntry<T>(
      value: value,
      expiresAt: now.add(ttl),
    );
  }

  void _pruneExpired(
    Map<String, _CacheEntry<dynamic>> bucket,
    DateTime now,
  ) {
    bucket.removeWhere((_, entry) => !now.isBefore(entry.expiresAt));
  }
}
