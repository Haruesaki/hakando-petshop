import 'dart:convert';

import '../models/category_dto.dart';
import '../models/product_dto.dart';
import 'catalog_api_service.dart';
import 'catalog_cache_store.dart';

/// Facade cache in-memory ber-TTL di atas [CatalogApiService] dengan dukungan pull-to-refresh.
class CachedCatalogService {
  CachedCatalogService({
    CatalogApiService? catalogApiService,
    CatalogCacheStore? cacheStore,
  })  : _catalogApiService = catalogApiService ?? CatalogApiService(),
        _cacheStore = cacheStore ?? CatalogCacheStore();

  final CatalogApiService _catalogApiService;
  final CatalogCacheStore _cacheStore;

  /// Mengambil daftar kategori terpaginasi dengan cache TTL kecuali [forceRefresh] aktif.
  Future<PaginatedCategoriesDto> getCategories({
    int? page,
    String? slugPrefix,
    bool forceRefresh = false,
  }) {
    final cacheKey = _buildKey('categories', <String, Object?>{
      'page': page,
      'slugPrefix': _normalizePrefix(slugPrefix),
    });

    return _getOrFetch<PaginatedCategoriesDto>(
      cacheKey: cacheKey,
      forceRefresh: forceRefresh,
      readCache: _cacheStore.getCategories,
      writeCache: _cacheStore.setCategories,
      fetchRemote: () => _catalogApiService.getCategories(
        page: page,
        slugPrefix: slugPrefix,
      ),
    );
  }

  /// Mengambil seluruh kategori lintas halaman melalui cache TTL per halaman.
  Future<List<CategoryDto>> getAllCategories({
    String? slugPrefix,
    int maxPages = 10,
    bool forceRefresh = false,
  }) {
    return CatalogApiService.collectAllCategories(
      (page) => getCategories(page: page, forceRefresh: forceRefresh),
      slugPrefix: slugPrefix,
      maxPages: maxPages,
    );
  }

  /// Mengambil detail kategori berdasarkan [categoryId] dengan cache TTL kecuali [forceRefresh] aktif.
  Future<CategoryDto> getCategoryDetail(
    int categoryId, {
    bool forceRefresh = false,
  }) {
    final cacheKey = _buildKey('category_detail', <String, Object?>{
      'categoryId': categoryId,
    });

    return _getOrFetch<CategoryDto>(
      cacheKey: cacheKey,
      forceRefresh: forceRefresh,
      readCache: _cacheStore.getCategoryDetail,
      writeCache: _cacheStore.setCategoryDetail,
      fetchRemote: () => _catalogApiService.getCategoryDetail(categoryId),
    );
  }

  /// Mengambil daftar produk terpaginasi dengan cache TTL kecuali [forceRefresh] aktif.
  Future<PaginatedProductsDto> getProducts({
    String? search,
    int? categoryId,
    num? minPrice,
    num? maxPrice,
    int? page,
    String? skuPrefix,
    String? categorySlugPrefix,
    bool forceRefresh = false,
  }) {
    final cacheKey = _buildKey('products', <String, Object?>{
      'search': _normalizeSearch(search),
      'categoryId': categoryId,
      'minPrice': minPrice,
      'maxPrice': maxPrice,
      'page': page,
      'skuPrefix': _normalizePrefix(skuPrefix),
      'categorySlugPrefix': _normalizePrefix(categorySlugPrefix),
    });

    return _getOrFetch<PaginatedProductsDto>(
      cacheKey: cacheKey,
      forceRefresh: forceRefresh,
      readCache: _cacheStore.getProducts,
      writeCache: _cacheStore.setProducts,
      fetchRemote: () => _catalogApiService.getProducts(
        search: search,
        categoryId: categoryId,
        minPrice: minPrice,
        maxPrice: maxPrice,
        page: page,
        skuPrefix: skuPrefix,
        categorySlugPrefix: categorySlugPrefix,
      ),
    );
  }

  /// Mengambil detail produk berdasarkan [productId] dengan cache TTL kecuali [forceRefresh] aktif.
  Future<ProductDto> getProductDetail(
    int productId, {
    bool forceRefresh = false,
  }) {
    final cacheKey = _buildKey('product_detail', <String, Object?>{
      'productId': productId,
    });

    return _getOrFetch<ProductDto>(
      cacheKey: cacheKey,
      forceRefresh: forceRefresh,
      readCache: _cacheStore.getProductDetail,
      writeCache: _cacheStore.setProductDetail,
      fetchRemote: () => _catalogApiService.getProductDetail(productId),
    );
  }

  /// Mengambil daftar produk terpaginasi pada kategori [categoryId] dengan cache TTL.
  Future<PaginatedProductsDto> getProductsByCategory(
    int categoryId, {
    int? page,
    String? skuPrefix,
    bool forceRefresh = false,
  }) {
    final cacheKey = _buildKey('products_by_category', <String, Object?>{
      'categoryId': categoryId,
      'page': page,
      'skuPrefix': _normalizePrefix(skuPrefix),
    });

    return _getOrFetch<PaginatedProductsDto>(
      cacheKey: cacheKey,
      forceRefresh: forceRefresh,
      readCache: _cacheStore.getProducts,
      writeCache: _cacheStore.setProducts,
      fetchRemote: () => _catalogApiService.getProductsByCategory(
        categoryId,
        page: page,
        skuPrefix: skuPrefix,
      ),
    );
  }

  /// Mencari produk langsung ke server tanpa menggunakan cache agar hasil selalu segar.
  Future<PaginatedProductsDto> searchProducts({
    required String keyword,
    int? categoryId,
    num? minPrice,
    num? maxPrice,
    int? page,
    String? skuPrefix,
    String? categorySlugPrefix,
  }) {
    return _catalogApiService.searchProducts(
      keyword: keyword,
      categoryId: categoryId,
      minPrice: minPrice,
      maxPrice: maxPrice,
      page: page,
      skuPrefix: skuPrefix,
      categorySlugPrefix: categorySlugPrefix,
    );
  }

  /// Menghapus seluruh entri cache kategori dan produk yang tersimpan.
  void invalidateCache() {
    _cacheStore.invalidateAll();
  }

  Future<T> _getOrFetch<T>({
    required String cacheKey,
    required bool forceRefresh,
    required T? Function(String key) readCache,
    required void Function(String key, T value) writeCache,
    required Future<T> Function() fetchRemote,
  }) async {
    if (!forceRefresh) {
      final cached = readCache(cacheKey);
      if (cached != null) {
        return cached;
      }
    }

    final fresh = await fetchRemote();
    writeCache(cacheKey, fresh);
    return fresh;
  }

  String _buildKey(String scope, Map<String, Object?> params) {
    return '$scope:${jsonEncode(params)}';
  }

  String? _normalizeSearch(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  String? _normalizePrefix(String? value) {
    final normalized = _normalizeSearch(value);
    return normalized?.toLowerCase();
  }
}
