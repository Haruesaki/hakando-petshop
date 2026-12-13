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

  void saveCategory({
    String? id,
    required String name,
    required String description,
    required bool isActive,
    String? imageName,
  }) {
    _repository.saveCategory(
      id: id,
      name: name,
      description: description,
      isActive: isActive,
      imageName: imageName,
    );
  }

  bool deleteCategory(String categoryId) {
    return _repository.deleteCategory(categoryId);
  }

  void _onRepoChanged() => notifyListeners();

  @override
  void dispose() {
    _repository.removeListener(_onRepoChanged);
    super.dispose();
  }
}