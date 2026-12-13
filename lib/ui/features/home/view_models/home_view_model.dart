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
    notifyListeners();
  }

  @override
  void dispose() {
    _catalogRepository.cartCountListenable.removeListener(_onRepositoryChanged);
    _chatRepository.threadsListenable.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
