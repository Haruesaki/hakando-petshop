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

  /// Mengambil seluruh kategori lintas halaman dengan batas aman [maxPages].
  Future<List<CategoryDto>> getAllCategories({
    String? slugPrefix,
    int maxPages = 10,
  }) {
    return collectAllCategories(
      (page) => getCategories(page: page),
      slugPrefix: slugPrefix,
      maxPages: maxPages,
    );
  }

  /// Helper bersama untuk mengumpulkan seluruh kategori dari sumber terpaginasi.
  static Future<List<CategoryDto>> collectAllCategories(
    Future<PaginatedCategoriesDto> Function(int page) fetchPage, {
    String? slugPrefix,
    int maxPages = 10,
  }) async {
    final collected = <CategoryDto>[];
    final seenIds = <int>{};
    final limit = maxPages < 1 ? 1 : maxPages;
    var page = 1;

    while (page <= limit) {
      final result = await fetchPage(page);
      for (final item in result.items) {
        if (seenIds.add(item.id)) {
          collected.add(item);
        }
      }
      if (!result.pagination.hasNextPage) {
        break;
      }
      page++;
    }

    final normalizedPrefix = slugPrefix?.trim().toLowerCase();
    if (normalizedPrefix == null || normalizedPrefix.isEmpty) {
      return List<CategoryDto>.unmodifiable(collected);
    }

    return collected
        .where((c) => c.slug.trim().toLowerCase().startsWith(normalizedPrefix))
        .toList(growable: false);
  }

  /// Menyaring daftar kategori agar hanya menyisakan kategori milik toko yang namanya mengandung kata [storePrefix] (default `'hewan'`, tidak peka huruf besar/kecil).
  static List<CategoryDto> filterStoreCategories(
    List<CategoryDto> categories, {
    String storePrefix = 'hewan',
  }) {
    // Filter lama berbasis prefix slug/nama 'hdk' (disimpan sebagai referensi):
    // final normalized = storePrefix.trim().toLowerCase();
    // if (normalized.isEmpty) {
    //   return List<CategoryDto>.unmodifiable(categories);
    // }
    //
    // return categories.where((category) {
    //   final slug = category.slug.trim().toLowerCase();
    //   final name = category.name.trim().toLowerCase();
    //   return slug == normalized ||
    //       slug.startsWith('$normalized-') ||
    //       name == normalized;
    // }).toList(growable: false);

    final normalized = storePrefix.trim().toLowerCase();
    if (normalized.isEmpty) {
      return List<CategoryDto>.unmodifiable(categories);
    }

    final wordPattern = RegExp(
      '(?:^|[^a-z0-9])${RegExp.escape(normalized)}(?:[^a-z0-9]|\$)',
      caseSensitive: false,
    );
    return categories
        .where((category) => wordPattern.hasMatch(category.name))
        .toList(growable: false);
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

  /// Membuat kategori baru (membutuhkan autentikasi admin).
  Future<CategoryDto> createCategory({
    required String name,
    String? slug,
    String? description,
    String? imagePath,
    List<int>? imageBytes,
    String? imageFilename,
    bool? isActive,
  }) async {
    final response = await _sendWriteRequest(
      method: 'POST',
      path: '/categories',
      payload: _buildCategoryPayload(
        name: name,
        slug: slug,
        description: description,
        isActive: isActive,
      ),
      imagePath: imagePath,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );
    return CategoryDto.fromJson(response);
  }

  /// Memperbarui kategori berdasarkan [categoryId] (membutuhkan autentikasi admin).
  Future<CategoryDto> updateCategory(
    int categoryId, {
    String? name,
    String? slug,
    String? description,
    String? imagePath,
    List<int>? imageBytes,
    String? imageFilename,
    bool? isActive,
  }) async {
    final response = await _sendWriteRequest(
      method: 'PUT',
      path: '/categories/$categoryId',
      payload: _buildCategoryPayload(
        name: name,
        slug: slug,
        description: description,
        isActive: isActive,
      ),
      imagePath: imagePath,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );
    return CategoryDto.fromJson(response);
  }

  /// Menghapus kategori berdasarkan [categoryId] (membutuhkan autentikasi admin).
  Future<void> deleteCategory(int categoryId) async {
    await _apiClient.delete(
      '/categories/$categoryId',
      requiresAuth: true,
    );
  }

  /// Membuat produk baru (membutuhkan autentikasi admin).
  Future<ProductDto> createProduct({
    int? categoryId,
    required String name,
    String? slug,
    required String sku,
    String? description,
    required num price,
    required int stock,
    num? weight,
    String? imagePath,
    List<int>? imageBytes,
    String? imageFilename,
    bool? isActive,
  }) async {
    final response = await _sendWriteRequest(
      method: 'POST',
      path: '/products',
      payload: _buildProductPayload(
        categoryId: categoryId,
        name: name,
        slug: slug,
        sku: sku,
        description: description,
        price: price,
        stock: stock,
        weight: weight,
        isActive: isActive,
      ),
      imagePath: imagePath,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );
    return ProductDto.fromJson(response);
  }

  /// Memperbarui produk berdasarkan [productId] (membutuhkan autentikasi admin).
  Future<ProductDto> updateProduct(
    int productId, {
    int? categoryId,
    String? name,
    String? slug,
    String? sku,
    String? description,
    num? price,
    int? stock,
    num? weight,
    String? imagePath,
    List<int>? imageBytes,
    String? imageFilename,
    bool? isActive,
  }) async {
    final response = await _sendWriteRequest(
      method: 'PUT',
      path: '/products/$productId',
      payload: _buildProductPayload(
        categoryId: categoryId,
        name: name,
        slug: slug,
        sku: sku,
        description: description,
        price: price,
        stock: stock,
        weight: weight,
        isActive: isActive,
      ),
      imagePath: imagePath,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );
    return ProductDto.fromJson(response);
  }

  /// Menghapus produk berdasarkan [productId] (membutuhkan autentikasi admin).
  Future<void> deleteProduct(int productId) async {
    await _apiClient.delete(
      '/products/$productId',
      requiresAuth: true,
    );
  }

  JsonMap _buildCategoryPayload({
    String? name,
    String? slug,
    String? description,
    bool? isActive,
  }) {
    final trimmedSlug = slug?.trim();
    return <String, dynamic>{
      'name': ?name,
      if (trimmedSlug != null && trimmedSlug.isNotEmpty) 'slug': trimmedSlug,
      'description': ?description,
      'is_active': ?isActive,
    };
  }

  JsonMap _buildProductPayload({
    int? categoryId,
    String? name,
    String? slug,
    String? sku,
    String? description,
    num? price,
    int? stock,
    num? weight,
    bool? isActive,
  }) {
    final trimmedSlug = slug?.trim();
    return <String, dynamic>{
      'category_id': ?categoryId,
      'name': ?name,
      if (trimmedSlug != null && trimmedSlug.isNotEmpty) 'slug': trimmedSlug,
      'sku': ?sku,
      'description': ?description,
      'price': ?price,
      'stock': ?stock,
      'weight': ?weight,
      'is_active': ?isActive,
    };
  }

  Map<String, String> _toMultipartFields(JsonMap payload) {
    return <String, String>{
      for (final entry in payload.entries)
        if (entry.value != null)
          entry.key: entry.value is bool
              ? ((entry.value as bool) ? '1' : '0')
              : entry.value.toString(),
    };
  }

  Future<JsonMap> _sendWriteRequest({
    required String method,
    required String path,
    required JsonMap payload,
    String? imagePath,
    List<int>? imageBytes,
    String? imageFilename,
  }) {
    final trimmedPath = imagePath?.trim();
    final hasImagePath = trimmedPath != null && trimmedPath.isNotEmpty;
    final hasImage = imageBytes != null || hasImagePath;
    final trimmedFilename = imageFilename?.trim();
    final resolvedFilename =
        trimmedFilename != null && trimmedFilename.isNotEmpty
            ? trimmedFilename
            : null;

    if (hasImage) {
      final fields = _toMultipartFields(payload);
      final sendMultipart = method == 'POST'
          ? _apiClient.postMultipart
          : _apiClient.putMultipart;
      return sendMultipart(
        path,
        fields: fields,
        fileField: 'image',
        filePath: hasImagePath ? trimmedPath : null,
        fileBytes: imageBytes,
        filename: resolvedFilename,
        requiresAuth: true,
      );
    }

    final sendJson = method == 'POST' ? _apiClient.post : _apiClient.put;
    return sendJson(
      path,
      body: payload,
      requiresAuth: true,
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
