import '../models/category_dto.dart';
import '../models/product_dto.dart';
import 'api_client.dart';

/// Layanan API publik untuk mengakses katalog kategori dan produk Mola Store.
class CatalogApiService {
  CatalogApiService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Mengambil daftar kategori terpaginasi dengan filter opsional awalan `slug`.
  Future<PaginatedCategoriesDto> getCategories({
    int? page,
    String? slugPrefix,
  }) async {
    final response = await _apiClient.get(
      '/categories',
      queryParameters: {
        'page': ?page,
      },
      requiresAuth: false,
    );

    final result = PaginatedCategoriesDto.fromJson(response);
    if (slugPrefix == null || slugPrefix.trim().isEmpty) {
      return result;
    }

    return PaginatedCategoriesDto(
      items: result.filterBySlugPrefix(slugPrefix),
      pagination: result.pagination,
    );
  }

  /// Mengambil detail kategori berdasarkan [categoryId] beserta jumlah produknya.
  Future<CategoryDto> getCategoryDetail(int categoryId) async {
    final response = await _apiClient.get(
      '/categories/$categoryId',
      requiresAuth: false,
    );
    return CategoryDto.fromJson(response);
  }

  /// Mengambil daftar produk terpaginasi dengan filter query API dan prefix lokal opsional.
  Future<PaginatedProductsDto> getProducts({
    String? search,
    int? categoryId,
    num? minPrice,
    num? maxPrice,
    int? page,
    String? skuPrefix,
    String? categorySlugPrefix,
  }) async {
    final response = await _apiClient.get(
      '/products',
      queryParameters: _buildProductQueryParameters(
        searchKey: 'search',
        searchValue: search,
        categoryId: categoryId,
        minPrice: minPrice,
        maxPrice: maxPrice,
        page: page,
      ),
      requiresAuth: false,
    );

    return _applyProductPrefixFilter(
      PaginatedProductsDto.fromJson(response),
      skuPrefix: skuPrefix,
      categorySlugPrefix: categorySlugPrefix,
    );
  }

  /// Mengambil detail produk berdasarkan [productId].
  Future<ProductDto> getProductDetail(int productId) async {
    final response = await _apiClient.get(
      '/products/$productId',
      requiresAuth: false,
    );
    return ProductDto.fromJson(response);
  }

  /// Mencari produk berdasarkan [keyword] (minimal 2 karakter setelah di-trim).
  Future<PaginatedProductsDto> searchProducts({
    required String keyword,
    int? categoryId,
    num? minPrice,
    num? maxPrice,
    int? page,
    String? skuPrefix,
    String? categorySlugPrefix,
  }) async {
    final trimmedKeyword = keyword.trim();
    if (trimmedKeyword.length < 2) {
      throw const ApiException('Kata kunci pencarian minimal 2 karakter.');
    }

    final response = await _apiClient.get(
      '/products/search',
      queryParameters: _buildProductQueryParameters(
        searchKey: 'keyword',
        searchValue: trimmedKeyword,
        categoryId: categoryId,
        minPrice: minPrice,
        maxPrice: maxPrice,
        page: page,
      ),
      requiresAuth: false,
    );

    return _applyProductPrefixFilter(
      PaginatedProductsDto.fromJson(response),
      skuPrefix: skuPrefix,
      categorySlugPrefix: categorySlugPrefix,
    );
  }

  /// Mengambil daftar produk terpaginasi untuk kategori [categoryId] tertentu.
  Future<PaginatedProductsDto> getProductsByCategory(
    int categoryId, {
    int? page,
    String? skuPrefix,
  }) async {
    final response = await _apiClient.get(
      '/products/category/$categoryId',
      queryParameters: {
        'page': ?page,
      },
      requiresAuth: false,
    );

    return _applyProductPrefixFilter(
      PaginatedProductsDto.fromJson(response),
      skuPrefix: skuPrefix,
    );
  }

  QueryMap _buildProductQueryParameters({
    required String searchKey,
    String? searchValue,
    int? categoryId,
    num? minPrice,
    num? maxPrice,
    int? page,
  }) {
    final trimmedSearch = searchValue?.trim();
    return <String, dynamic>{
      if (trimmedSearch != null && trimmedSearch.isNotEmpty)
        searchKey: trimmedSearch,
      'category_id': ?categoryId,
      'min_price': ?minPrice,
      'max_price': ?maxPrice,
      'page': ?page,
    };
  }

  PaginatedProductsDto _applyProductPrefixFilter(
    PaginatedProductsDto result, {
    String? skuPrefix,
    String? categorySlugPrefix,
  }) {
    final hasSkuPrefix = skuPrefix != null && skuPrefix.trim().isNotEmpty;
    final hasCategoryPrefix =
        categorySlugPrefix != null && categorySlugPrefix.trim().isNotEmpty;
    if (!hasSkuPrefix && !hasCategoryPrefix) {
      return result;
    }

    return PaginatedProductsDto(
      items: result.filterByPrefix(
        skuPrefix: skuPrefix,
        categorySlugPrefix: categorySlugPrefix,
      ),
      pagination: result.pagination,
      keyword: result.keyword,
      category: result.category,
    );
  }
}
