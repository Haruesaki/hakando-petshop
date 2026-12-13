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
    _catalogRepository.cartCountListenable.addListener(_onRepositoryChanged);
    _chatRepository.threadsListenable.addListener(_onRepositoryChanged);
  }

  static const List<String> filterChips = [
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
  String get selectedFilter => _selectedFilter;

  CatalogSortOption _sortOption = CatalogSortOption.terpopuler;
  CatalogSortOption get sortOption => _sortOption;

  int get cartCount => _catalogRepository.cartCount;

  List<ProductItem> get products {
    return _catalogRepository.filterProducts(
      mallFilter: _selectedFilter,
      sortBy: _sortOption,
    );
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
    notifyListeners();
  }

  @override
  void dispose() {
    _catalogRepository.cartCountListenable.removeListener(_onRepositoryChanged);
    _chatRepository.threadsListenable.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
