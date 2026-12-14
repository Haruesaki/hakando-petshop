import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../domain/models/catalog_models.dart';

/// Mengelola state UI untuk layar 05 - Beranda dan 05b - Beranda (Kategori).
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    CatalogRepository? catalogRepository,
    ChatRepository? chatRepository,
    this.greetingName = 'Siti',
    this.userInitials = 'SR',
    this.petSubtitle = 'Kebutuhan Mochi & Bobi hari ini',
    bool? hasUnreadChat,
  })  : _catalogRepository = catalogRepository ?? CatalogRepository.shared,
        _chatRepository = chatRepository ?? ChatRepository.shared,
        _hasUnreadChatOverride = hasUnreadChat {
    _catalogRepository.catalogVersionListenable.addListener(_onRepositoryChanged);
    _catalogRepository.cartCountListenable.addListener(_onRepositoryChanged);
    _chatRepository.threadsListenable.addListener(_onRepositoryChanged);
  }

  final CatalogRepository _catalogRepository;
  final ChatRepository _chatRepository;
  final String greetingName;
  final String userInitials;
  final String petSubtitle;
  final bool? _hasUnreadChatOverride;

  bool get hasUnreadChat =>
      _hasUnreadChatOverride ?? (_chatRepository.totalUnreadCount > 0);

  bool _isCategoriesExpanded = false;
  bool get isCategoriesExpanded => _isCategoriesExpanded;

  int _activePromoIndex = 0;
  int get activePromoIndex => _activePromoIndex;

  bool _isLoading = false;
  bool get isLoading => _isLoading || _catalogRepository.isHydratingCatalog;

  String? get errorMessage => _catalogRepository.catalogError;

  bool _isDisposed = false;

  int get cartCount => _catalogRepository.cartCount;

  List<PromoBannerItem> get promoBanners => _catalogRepository.getPromoBanners();

  List<CategoryItem> get allCategories => _catalogRepository.getCategories();

  List<CategoryItem> get visibleCategories {
    final categories = allCategories;
    if (_isCategoriesExpanded || categories.length <= 4) {
      return categories;
    }
    return categories.take(4).toList(growable: false);
  }

  List<ProductItem> get bestSellers =>
      _catalogRepository.getBestSellerProducts();

  /// Memuat ulang data katalog dan keranjang dari API saat tersedia.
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

  void toggleCategoriesExpanded() {
    _isCategoriesExpanded = !_isCategoriesExpanded;
    notifyListeners();
  }

  void setPromoIndex(int index) {
    if (_activePromoIndex == index) return;
    _activePromoIndex = index;
    notifyListeners();
  }

  void _onRepositoryChanged() {
    if (!_isDisposed) {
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
