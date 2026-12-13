import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../domain/models/catalog_models.dart';
import '../../../../domain/models/transaction_models.dart';

/// ViewModel untuk layar 10 - Keranjang.
class CartViewModel extends ChangeNotifier {
  CartViewModel({CatalogRepository? catalogRepository})
      : _catalogRepository = catalogRepository ?? CatalogRepository.shared {
    _catalogRepository.cartItemsListenable.addListener(_onRepositoryCartChanged);
  }

  final CatalogRepository _catalogRepository;

  bool _isSyncing = false;
  bool _disposed = false;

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

  bool get isSyncing => _isSyncing;

  String? get errorMessage => _catalogRepository.cartError;

  List<CartItem> get unavailableItems =>
      _catalogRepository.unavailableCartItems;

  Set<String> get unavailableItemKeys =>
      _catalogRepository.unavailableCartItemKeys;

  bool get hasUnavailableItems => _catalogRepository.hasUnavailableCartItems;

  PromoVoucher? get appliedVoucher => _catalogRepository.appliedVoucher;

  List<PromoVoucher> get availableVouchers =>
      CatalogRepository.availableVouchers;

  /// Menyinkronkan keranjang belanja dari server saat remote API aktif & login.
  Future<void> syncCart() async {
    if (_isSyncing || _disposed) return;

    _isSyncing = true;
    notifyListeners();
    try {
      await _catalogRepository.syncCartFromApi();
    } finally {
      _isSyncing = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  void toggleSelectAll() {
    _catalogRepository.toggleSelectAllCartItems(!allSelected);
  }

  void toggleItemSelected(String itemKey) {
    _catalogRepository.toggleCartItemSelected(itemKey);
  }

  Future<void> incrementItem(String itemKey, int currentQuantity) {
    return _runCartMutation(
      () => _catalogRepository.updateCartItemQuantityAsync(
        itemKey,
        currentQuantity + 1,
      ),
    );
  }

  Future<void> decrementItem(String itemKey, int currentQuantity) async {
    if (currentQuantity <= 1) return;
    await _runCartMutation(
      () => _catalogRepository.updateCartItemQuantityAsync(
        itemKey,
        currentQuantity - 1,
      ),
    );
  }

  Future<void> removeItem(String itemKey) {
    return _runCartMutation(
      () => _catalogRepository.removeCartItemAsync(itemKey),
    );
  }

  Future<void> removeSelectedItems() {
    return _runCartMutation(_catalogRepository.removeSelectedCartItemsAsync);
  }

  void selectVoucher(PromoVoucher? voucher) {
    _catalogRepository.selectVoucher(voucher);
  }

  Future<void> _runCartMutation(Future<void> Function() action) async {
    await action();
    if (!_disposed && _catalogRepository.cartError != null) {
      notifyListeners();
    }
  }

  void _onRepositoryCartChanged() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _catalogRepository.cartItemsListenable.removeListener(
      _onRepositoryCartChanged,
    );
    super.dispose();
  }
}
