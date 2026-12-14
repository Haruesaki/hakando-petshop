import 'package:flutter/foundation.dart';

import '../../../../data/repositories/admin_repository.dart';
import '../../../../domain/models/admin_models.dart';

/// Mengelola filter, pencarian, stok, dan CRUD untuk A02 & A06.
class AdminProductsViewModel extends ChangeNotifier {
  AdminProductsViewModel({AdminRepository? repository})
      : _repository = repository ?? AdminRepository.shared {
    _repository.addListener(_onRepoChanged);
  }

  final AdminRepository _repository;

  bool get isSyncing => _repository.isSyncing;
  String? get lastError => _repository.lastError;

  AdminProductFilter _selectedFilter = AdminProductFilter.semua;
  AdminProductFilter get selectedFilter => _selectedFilter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  List<AdminCategory> get categories => _repository.categories;
  int get totalCount => _repository.products.length;
  int get lowStockCount => _repository.lowStockCount;

  List<AdminProduct> get filteredProducts {
    final query = _searchQuery.trim().toLowerCase();
    return _repository.products.where((product) {
      switch (_selectedFilter) {
        case AdminProductFilter.semua:
          break;
        case AdminProductFilter.aktif:
          if (product.status != AdminProductStatus.aktif) return false;
        case AdminProductFilter.stokTipis:
          if (product.status != AdminProductStatus.stokTipis) return false;
        case AdminProductFilter.nonaktif:
          if (product.status != AdminProductStatus.nonaktif) return false;
      }

      if (query.isNotEmpty) {
        final matchName = product.name.toLowerCase().contains(query);
        final matchSku = product.sku.toLowerCase().contains(query);
        final matchCat = product.categoryName.toLowerCase().contains(query);
        if (!matchName && !matchSku && !matchCat) return false;
      }
      return true;
    }).toList(growable: false);
  }

  void setFilter(AdminProductFilter filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  Future<void> refreshData({bool force = true}) {
    return _repository.syncFromApi(force: force);
  }

  Future<bool> updateStock(String productId, int newStock) {
    return _repository.updateProductStockAsync(productId, newStock);
  }

  Future<bool> deleteProduct(String productId) {
    return _repository.deleteProductAsync(productId);
  }

  Future<bool> saveProduct({
    String? id,
    required String name,
    required String categoryId,
    String? slug,
    required String sku,
    required int price,
    required int stock,
    required double weightKg,
    required String description,
    required bool isActive,
    String? imageName,
    String? imagePath,
    List<int>? imageBytes,
    String? imageFilename,
  }) {
    return _repository.saveProductAsync(
      id: id,
      name: name,
      categoryId: categoryId,
      slug: slug,
      sku: sku,
      price: price,
      stock: stock,
      weightKg: weightKg,
      description: description,
      isActive: isActive,
      imageName: imageName,
      imagePath: imagePath,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );
  }

  void _onRepoChanged() => notifyListeners();

  @override
  void dispose() {
    _repository.removeListener(_onRepoChanged);
    super.dispose();
  }
}