import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../data/services/search_debouncer.dart';
import '../../../../domain/models/catalog_models.dart';

/// Mengelola state riwayat pencarian, kata kunci populer, dan hasil cepat
/// untuk layar 09 - Pencarian.
class SearchViewModel extends ChangeNotifier {
  SearchViewModel({
    CatalogRepository? catalogRepository,
    SearchDebouncer? debouncer,
    String initialQuery = '',
  })  : _catalogRepository = catalogRepository ?? CatalogRepository.shared,
        _debouncer =
            debouncer ?? SearchDebouncer(delay: const Duration(milliseconds: 400)) {
    queryController = TextEditingController(text: initialQuery);
    _query = initialQuery;
  }

  final CatalogRepository _catalogRepository;
  final SearchDebouncer _debouncer;
  late final TextEditingController queryController;
  final FocusNode searchFocusNode = FocusNode();

  String _query = '';
  String get query => _query;

  List<ProductItem>? _remoteSearchResults;
  bool _isSearchingRemote = false;
  bool get isSearchingRemote => _isSearchingRemote;

  int _searchEpoch = 0;
  bool _isDisposed = false;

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
    if (trimmed.length >= 2 && _remoteSearchResults != null) {
      return _remoteSearchResults!;
    }
    return _catalogRepository.filterProducts(
      query: trimmed,
      sortBy: CatalogSortOption.terlaris,
    );
  }

  void onQueryChanged(String value) {
    _query = value;
    _searchEpoch++;
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      _debouncer.cancel();
      _remoteSearchResults = null;
      _isSearchingRemote = false;
      notifyListeners();
      return;
    }

    _remoteSearchResults = null;
    final currentEpoch = _searchEpoch;
    notifyListeners();

    _debouncer.run(() {
      unawaited(_executeRemoteSearch(trimmed, currentEpoch));
    });
  }

  void clearQuery() {
    _searchEpoch++;
    _debouncer.cancel();
    _remoteSearchResults = null;
    _isSearchingRemote = false;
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
    _searchEpoch++;
    _debouncer.cancel();
    _remoteSearchResults = null;

    final trimmed = keyword.trim();
    if (trimmed.length >= 2) {
      final currentEpoch = _searchEpoch;
      unawaited(_executeRemoteSearch(trimmed, currentEpoch));
    } else {
      _isSearchingRemote = false;
      notifyListeners();
    }
  }

  void submitSearch([String? submitted]) {
    final value = (submitted ?? queryController.text).trim();
    if (value.isNotEmpty) {
      _catalogRepository.addRecentSearch(value);
      _query = value;
      if (submitted != null && value.length >= 2) {
        _searchEpoch++;
        _debouncer.cancel();
        _remoteSearchResults = null;
        unawaited(_executeRemoteSearch(value, _searchEpoch));
      } else {
        notifyListeners();
      }
    }
  }

  Future<void> _executeRemoteSearch(String keyword, int epoch) async {
    if (_isDisposed || epoch != _searchEpoch) return;
    _isSearchingRemote = true;
    notifyListeners();

    try {
      final results = await _catalogRepository.searchProductsRemote(keyword);
      if (_isDisposed || epoch != _searchEpoch) return;
      _remoteSearchResults = results;
    } finally {
      if (!_isDisposed && epoch == _searchEpoch) {
        _isSearchingRemote = false;
        notifyListeners();
      }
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
    _isDisposed = true;
    _debouncer.dispose();
    queryController.dispose();
    searchFocusNode.dispose();
    super.dispose();
  }
}
