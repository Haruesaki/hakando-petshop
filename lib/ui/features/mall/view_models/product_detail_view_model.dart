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

  bool get isOutOfStock => product.stock <= 0;

  bool _isAddingToCart = false;
  bool get isAddingToCart => _isAddingToCart;

  String? _cartError;
  String? get cartError => _cartError;

  bool _isDisposed = false;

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

  /// Menambahkan produk ke keranjang secara async dengan penjaga stok.
  Future<bool> addToCart() async {
    if (isOutOfStock) {
      _cartError = 'Stok produk habis.';
      notifyListeners();
      return false;
    }
    if (_isAddingToCart || _isDisposed) return false;

    _isAddingToCart = true;
    _cartError = null;
    notifyListeners();

    try {
      final previousCount = _catalogRepository.cartCount;
      await _catalogRepository.addToCartAsync(
        product: product,
        variant: _selectedVariant,
        quantity: 1,
      );
      final repoError = _catalogRepository.cartError;
      if (repoError != null &&
          repoError.isNotEmpty &&
          _catalogRepository.cartCount == previousCount) {
        _cartError = repoError;
        return false;
      }
      return true;
    } catch (e) {
      _cartError = e.toString();
      return false;
    } finally {
      _isAddingToCart = false;
      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  void _onCartCountChanged() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _catalogRepository.cartCountListenable.removeListener(_onCartCountChanged);
    super.dispose();
  }
}
