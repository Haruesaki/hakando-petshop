import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../domain/models/catalog_models.dart';

/// Mengelola state filter kategori, urutan, dan daftar produk untuk 06 - Mall.
class MallViewModel extends ChangeNotifier {
  MallViewModel({
    CatalogRepository? catalogRepository,
    ChatRepository? chatRepository,
    bool? hasUnreadChat,
  })  : _catalogRepository = catalogRepository ?? CatalogRepository.shared,
        _chatRepository = chatRepository ?? ChatRepository.shared,
        _hasUnreadChatOverride = hasUnreadChat {
    _catalogRepository.catalogVersionListenable.addListener(_onRepositoryChanged);
    _catalogRepository.cartCountListenable.addListener(_onRepositoryChanged);
    _chatRepository.threadsListenable.addListener(_onRepositoryChanged);
  }

  static const List<String> defaultFilterChips = [
    'Semua',
    'Makanan',
    'Perawatan',
    'Vitamin',
    'Mainan',
    'Pasir',
    'Aksesoris',
  ];

  final CatalogRepository _catalogRepository;
  final ChatRepository _chatRepository;
  final bool? _hasUnreadChatOverride;

  bool get hasUnreadChat =>
      _hasUnreadChatOverride ?? (_chatRepository.totalUnreadCount > 0);

  String _selectedFilter = 'Semua';
  String get selectedFilter {
    if (_catalogRepository.catalogVersionListenable.value > 0) {
      final chips = filterChips;
      return chips.contains(_selectedFilter) ? _selectedFilter : 'Semua';
    }
    return _selectedFilter;
  }

  CatalogSortOption _sortOption = CatalogSortOption.terpopuler;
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

  List<String> get filterChips {
    if (_catalogRepository.catalogVersionListenable.value == 0) {
      return defaultFilterChips;
    }
    final dynamicNames = _catalogRepository
        .getCategories()
        .map((category) => category.name.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (dynamicNames.isEmpty) {
      return defaultFilterChips;
    }
    return ['Semua', ...dynamicNames];
  }

  List<ProductItem> get products {
    final activeFilter = selectedFilter;
    if (activeFilter != 'Semua') {
      final matchedCategory = _catalogRepository
          .getCategories()
          .where((c) => c.name.trim() == activeFilter)
          .firstOrNull;
      if (matchedCategory != null && int.tryParse(matchedCategory.id) != null) {
        return _catalogRepository.filterProducts(
          categoryId: matchedCategory.id,
          sortBy: _sortOption,
        );
      }
    }
    return _catalogRepository.filterProducts(
      mallFilter: activeFilter,
      sortBy: _sortOption,
    );
  }

  /// Menghidrasi katalog dan keranjang dari server saat tersedia.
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

  /// Memuat halaman produk berikutnya jika paginasi remote masih tersedia.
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

  void selectFilter(String filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  void selectSort(CatalogSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    notifyListeners();
  }

  void _onRepositoryChanged() {
    if (!_isDisposed) {
      if (_catalogRepository.catalogVersionListenable.value > 0 &&
          !filterChips.contains(_selectedFilter)) {
        _selectedFilter = 'Semua';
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
    _chatRepository.threadsListenable.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
