import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../domain/models/catalog_models.dart';

/// Mengelola state varian ukuran, galeri, wishlist, dan aksi keranjang
/// untuk layar 08 - Detail Barang.
class ProductDetailViewModel extends ChangeNotifier {
  ProductDetailViewModel({
    required this.product,
    CatalogRepository? catalogRepository,
  }) : _catalogRepository = catalogRepository ?? CatalogRepository.shared {
    _selectedVariant = product.variants.contains('2kg')
        ? '2kg'
        : (product.variants.isNotEmpty ? product.variants.first : 'Standar');
    _catalogRepository.cartCountListenable.addListener(_onCartCountChanged);
  }

  final ProductItem product;
  final CatalogRepository _catalogRepository;

  late String _selectedVariant;
  String get selectedVariant => _selectedVariant;

  int _activeSlideIndex = 0;
  int get activeSlideIndex => _activeSlideIndex;

  bool get isFavorite => _catalogRepository.isFavorite(product.id);

  int get cartCount => _catalogRepository.cartCount;

  void selectVariant(String variant) {
    if (_selectedVariant == variant) return;
    _selectedVariant = variant;
    notifyListeners();
  }

  void setSlideIndex(int index) {
    if (_activeSlideIndex == index) return;
    _activeSlideIndex = index;
    notifyListeners();
  }

  void toggleFavorite() {
    _catalogRepository.toggleFavorite(product.id);
    notifyListeners();
  }

  void addToCart() {
    _catalogRepository.addToCart(
      product: product,
      variant: _selectedVariant,
      quantity: 1,
    );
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
