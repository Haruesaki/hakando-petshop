import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../domain/models/catalog_models.dart';

/// Mengelola state sub-kategori, urutan, dan produk untuk 14 - Detail Kategori.
class CategoryDetailViewModel extends ChangeNotifier {
  CategoryDetailViewModel({
    required this.categoryId,
    CatalogRepository? catalogRepository,
  }) : _catalogRepository = catalogRepository ?? CatalogRepository.shared {
    _catalogRepository.cartCountListenable.addListener(_onCartCountChanged);
  }

  final String categoryId;
  final CatalogRepository _catalogRepository;

  String _selectedSubCategory = 'Semua';
  String get selectedSubCategory => _selectedSubCategory;

  CatalogSortOption _sortOption = CatalogSortOption.terlaris;
  CatalogSortOption get sortOption => _sortOption;

  int get cartCount => _catalogRepository.cartCount;

  CategoryItem get category => _catalogRepository.getCategoryById(categoryId);

  List<String> get subCategories => category.subCategories;

  List<ProductItem> get products {
    return _catalogRepository.filterProducts(
      categoryId: category.id,
      subCategory: _selectedSubCategory,
      sortBy: _sortOption,
    );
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

  void _onCartCountChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _catalogRepository.cartCountListenable.removeListener(_onCartCountChanged);
    super.dispose();
  }
}
