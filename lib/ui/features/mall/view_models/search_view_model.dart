import 'package:flutter/material.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../domain/models/catalog_models.dart';

/// Mengelola state riwayat pencarian, kata kunci populer, dan hasil cepat
/// untuk layar 09 - Pencarian.
class SearchViewModel extends ChangeNotifier {
  SearchViewModel({
    CatalogRepository? catalogRepository,
    String initialQuery = '',
  }) : _catalogRepository = catalogRepository ?? CatalogRepository.shared {
    queryController = TextEditingController(text: initialQuery);
    _query = initialQuery;
  }

  final CatalogRepository _catalogRepository;
  late final TextEditingController queryController;
  final FocusNode searchFocusNode = FocusNode();

  String _query = '';
  String get query => _query;

  List<String> get recentSearches => _catalogRepository.recentSearches;

  List<String> get popularKeywords => CatalogRepository.popularSearchKeywords;

  List<ProductItem> get quickResults {
    final trimmed = _query.trim();
    if (trimmed.isEmpty) {
      return _catalogRepository
          .filterProducts(sortBy: CatalogSortOption.terlaris)
          .take(4)
          .toList(growable: false);
    }
    return _catalogRepository.filterProducts(
      query: trimmed,
      sortBy: CatalogSortOption.terlaris,
    );
  }

  void onQueryChanged(String value) {
    _query = value;
    notifyListeners();
  }

  void clearQuery() {
    queryController.clear();
    _query = '';
    searchFocusNode.requestFocus();
    notifyListeners();
  }

  void applyKeyword(String keyword) {
    queryController.text = keyword;
    queryController.selection = TextSelection.collapsed(offset: keyword.length);
    _query = keyword;
    _catalogRepository.addRecentSearch(keyword);
    notifyListeners();
  }

  void submitSearch([String? submitted]) {
    final value = (submitted ?? queryController.text).trim();
    if (value.isNotEmpty) {
      _catalogRepository.addRecentSearch(value);
      _query = value;
      notifyListeners();
    }
  }

  void removeRecentSearch(String keyword) {
    _catalogRepository.removeRecentSearch(keyword);
    notifyListeners();
  }

  void clearRecentSearches() {
    _catalogRepository.clearRecentSearches();
    notifyListeners();
  }

  @override
  void dispose() {
    queryController.dispose();
    searchFocusNode.dispose();
    super.dispose();
  }
}
