import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../domain/models/catalog_models.dart';
import '../../../../domain/models/transaction_models.dart';

/// ViewModel untuk layar 10 - Keranjang.
class CartViewModel extends ChangeNotifier {
  CartViewModel({CatalogRepository? catalogRepository})
      : _catalogRepository = catalogRepository ?? CatalogRepository.shared {
    _catalogRepository.cartItemsListenable.addListener(notifyListeners);
  }

  final CatalogRepository _catalogRepository;

  List<CartItem> get items => _catalogRepository.cartItems;

  List<CartItem> get selectedItems =>
      items.where((item) => item.isSelected).toList(growable: false);

  int get totalBadgeCount => _catalogRepository.cartCount;

  int get totalProductCount => items.length;

  int get selectedItemCount =>
      selectedItems.fold(0, (sum, item) => sum + item.quantity);

  int get selectedSubtotal =>
      selectedItems.fold(0, (sum, item) => sum + item.lineTotal);

  String get formattedSelectedSubtotal => formatRupiah(selectedSubtotal);

  bool get allSelected =>
      items.isNotEmpty && items.every((item) => item.isSelected);

  bool get hasSelectedItems => selectedItems.isNotEmpty;

  PromoVoucher? get appliedVoucher => _catalogRepository.appliedVoucher;

  List<PromoVoucher> get availableVouchers =>
      CatalogRepository.availableVouchers;

  void toggleSelectAll() {
    _catalogRepository.toggleSelectAllCartItems(!allSelected);
  }

  void toggleItemSelected(String itemKey) {
    _catalogRepository.toggleCartItemSelected(itemKey);
  }

  void incrementItem(String itemKey, int currentQuantity) {
    _catalogRepository.updateCartItemQuantity(itemKey, currentQuantity + 1);
  }

  void decrementItem(String itemKey, int currentQuantity) {
    if (currentQuantity <= 1) return;
    _catalogRepository.updateCartItemQuantity(itemKey, currentQuantity - 1);
  }

  void removeItem(String itemKey) {
    _catalogRepository.removeCartItem(itemKey);
  }

  void removeSelectedItems() {
    _catalogRepository.removeSelectedCartItems();
  }

  void selectVoucher(PromoVoucher? voucher) {
    _catalogRepository.selectVoucher(voucher);
  }

  @override
  void dispose() {
    _catalogRepository.cartItemsListenable.removeListener(notifyListeners);
    super.dispose();
  }
}
