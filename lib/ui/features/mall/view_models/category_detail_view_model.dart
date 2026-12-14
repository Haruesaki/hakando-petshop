import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../domain/models/catalog_models.dart';

/// Mengelola state sub-kategori, urutan, dan produk untuk 14 - Detail Kategori.
class CategoryDetailViewModel extends ChangeNotifier {
  CategoryDetailViewModel({
    required this.categoryId,
    CatalogRepository? catalogRepository,
  }) : _catalogRepository = catalogRepository ?? CatalogRepository.shared {
    _catalogRepository.catalogVersionListenable.addListener(_onRepositoryChanged);
    _catalogRepository.cartCountListenable.addListener(_onRepositoryChanged);
  }

  final String categoryId;
  final CatalogRepository _catalogRepository;

  String _selectedSubCategory = 'Semua';
  String get selectedSubCategory {
    final options = subCategories;
    return options.contains(_selectedSubCategory)
        ? _selectedSubCategory
        : 'Semua';
  }

  CatalogSortOption _sortOption = CatalogSortOption.terlaris;
  CatalogSortOption get sortOption => _sortOption;

  bool _isLoading = false;
  bool get isLoading => _isLoading || _catalogRepository.isHydratingCatalog;

  bool _isLoadingMore = false;
  bool get isLoadingMore =>
      _isLoadingMore || _catalogRepository.isLoadingMoreProducts;

  bool get hasMore => _catalogRepository.hasMoreRemoteProducts;

  String? get errorMessage => _catalogRepository.catalogError;

  bool _isDisposed = false;

  int get cartCount => _catalogRepository.cartCount;

  CategoryItem get category {
    final categories = _catalogRepository.getCategories();
    for (final item in categories) {
      if (item.id == categoryId) return item;
    }
    final targetLower = categoryId.toLowerCase();
    for (final item in categories) {
      if (item.name.toLowerCase().contains(targetLower)) {
        return item;
      }
    }
    return _catalogRepository.getCategoryById(categoryId);
  }

  List<String> get subCategories {
    final subs = category.subCategories;
    return subs.isEmpty ? const ['Semua'] : subs;
  }

  List<ProductItem> get products {
    return _catalogRepository.filterProducts(
      categoryId: category.id,
      subCategory: selectedSubCategory,
      sortBy: _sortOption,
    );
  }

  /// Menghidrasi ulang katalog kategori dan keranjang dari API saat tersedia.
  Future<void> initialize({bool forceRefresh = false}) async {
    if (_isLoading || _isDisposed) return;
    _isLoading = true;
    final shouldHydrate = forceRefresh ||
        _catalogRepository.catalogVersionListenable.value == 0;
    final future = Future.wait([
      if (shouldHydrate)
        _catalogRepository.hydrateFromApi(forceRefresh: forceRefresh),
      _catalogRepository.syncCartFromApi(),
    ]);
    if (_catalogRepository.isHydratingCatalog && !_isDisposed) {
      notifyListeners();
    }

    try {
      await future;
    } finally {
      _isLoading = false;
      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  /// Memuat halaman produk berikutnya saat paginasi remote tersedia.
  Future<void> loadMore() async {
    if (!hasMore || isLoadingMore || _isLoading || _isDisposed) return;
    _isLoadingMore = true;
    notifyListeners();

    try {
      await _catalogRepository.loadMoreProducts();
    } finally {
      _isLoadingMore = false;
      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  void selectSubCategory(String subCategory) {
    if (_selectedSubCategory == subCategory) return;
    _selectedSubCategory = subCategory;
    notifyListeners();
  }

  void selectSort(CatalogSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    notifyListeners();
  }

  void _onRepositoryChanged() {
    if (!_isDisposed) {
      if (!subCategories.contains(_selectedSubCategory)) {
        _selectedSubCategory = 'Semua';
      }
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _catalogRepository.catalogVersionListenable
        .removeListener(_onRepositoryChanged);
    _catalogRepository.cartCountListenable.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
