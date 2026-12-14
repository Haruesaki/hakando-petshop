import 'package:flutter/foundation.dart';

import '../../../../data/repositories/admin_repository.dart';
import '../../../../domain/models/admin_models.dart';

/// Mengelola daftar, pencarian, penguncian hapus, dan CRUD kategori (A03 & A07).
class AdminCategoriesViewModel extends ChangeNotifier {
  AdminCategoriesViewModel({AdminRepository? repository})
      : _repository = repository ?? AdminRepository.shared {
    _repository.addListener(_onRepoChanged);
  }

  final AdminRepository _repository;

  bool get isSyncing => _repository.isSyncing;
  String? get lastError => _repository.lastError;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  List<AdminCategory> get filteredCategories {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _repository.categories;
    return _repository.categories.where((cat) {
      return cat.name.toLowerCase().contains(query) ||
          cat.description.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  int productCountFor(String categoryId) =>
      _repository.productCountForCategory(categoryId);

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  Future<void> refreshData({bool force = true}) {
    return _repository.syncFromApi(force: force);
  }

  Future<bool> saveCategory({
    String? id,
    required String name,
    String? slug,
    required String description,
    required bool isActive,
    String? imageName,
    String? imagePath,
    List<int>? imageBytes,
    String? imageFilename,
  }) {
    return _repository.saveCategoryAsync(
      id: id,
      name: name,
      slug: slug,
      description: description,
      isActive: isActive,
      imageName: imageName,
      imagePath: imagePath,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );
  }

  Future<String?> deleteCategory(String categoryId) {
    return _repository.deleteCategoryAsync(categoryId);
  }

  void _onRepoChanged() => notifyListeners();

  @override
  void dispose() {
    _repository.removeListener(_onRepoChanged);
    super.dispose();
  }
}