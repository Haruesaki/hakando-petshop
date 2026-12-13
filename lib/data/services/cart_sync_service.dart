import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/cart_dto.dart';
import 'api_client.dart';
import 'auth_session_bus.dart';
import 'cart_api_service.dart';

/// Layanan sinkronisasi state keranjang belanja secara reaktif untuk UI.
class CartSyncService extends ChangeNotifier {
  CartSyncService({
    CartApiService? cartApiService,
    AuthSessionBus? sessionBus,
  })  : _cartApiService = cartApiService ?? CartApiService(),
        _sessionBus = sessionBus ?? AuthSessionBus.shared {
    _sessionSubscription = _sessionBus.stream.listen((_) {
      if (_suppressBusReset) {
        _suppressBusReset = false;
        return;
      }
      resetLocalState();
    });
  }

  final CartApiService _cartApiService;
  final AuthSessionBus _sessionBus;
  late final StreamSubscription<AuthSessionExpiredEvent> _sessionSubscription;

  /// Notifier jumlah item keranjang untuk badge navigasi secara efisien.
  final ValueNotifier<int> badgeCountNotifier = ValueNotifier<int>(0);

  CartDto? _cart;
  bool _isSyncing = false;
  String? _lastError;
  bool _disposed = false;
  bool _suppressBusReset = false;

  CartDto? get cart => _cart;
  List<CartItemDto> get items => _cart?.items ?? const <CartItemDto>[];
  int get badgeCount => badgeCountNotifier.value;
  bool get isSyncing => _isSyncing;
  String? get lastError => _lastError;

  /// Daftar item keranjang yang produknya nonaktif atau jumlahnya tidak valid.
  List<CartItemDto> get unavailableItems {
    final currentCart = _cart;
    if (currentCart == null || currentCart.items.isEmpty) {
      return const <CartItemDto>[];
    }
    return currentCart.items
        .where((item) => !item.product.isActive || item.quantity <= 0)
        .toList(growable: false);
  }

  bool get hasUnavailableItems => unavailableItems.isNotEmpty;

  /// Menyinkronkan keranjang aktif dari server.
  Future<CartDto?> syncCart() => _runSyncAction(_cartApiService.getCart);

  /// Menambahkan produk ke keranjang lalu menyinkronkan respons server.
  Future<CartDto?> addItem({
    required int productId,
    required int quantity,
  }) {
    return _runSyncAction(
      () => _cartApiService.addItem(
        productId: productId,
        quantity: quantity,
      ),
    );
  }

  /// Memperbarui jumlah item keranjang lalu menyinkronkan respons server.
  Future<CartDto?> updateItemQuantity({
    required int itemId,
    required int quantity,
  }) {
    return _runSyncAction(
      () => _cartApiService.updateItemQuantity(
        itemId: itemId,
        quantity: quantity,
      ),
    );
  }

  /// Menghapus satu item dari keranjang lalu menyinkronkan respons server.
  Future<CartDto?> removeItem(int itemId) {
    return _runSyncAction(() => _cartApiService.removeItem(itemId));
  }

  /// Mengosongkan seluruh item keranjang lalu menyinkronkan respons server.
  Future<CartDto?> clearCart() => _runSyncAction(_cartApiService.clearCart);

  Future<CartDto?> _runSyncAction(Future<CartDto> Function() action) async {
    if (_disposed) return null;

    _suppressBusReset = false;
    _isSyncing = true;
    _lastError = null;
    _safeNotify();

    try {
      final syncedCart = await action();
      if (_disposed) return null;

      _cart = syncedCart;
      badgeCountNotifier.value = syncedCart.totalItems;
      _isSyncing = false;
      _safeNotify();
      return syncedCart;
    } on ApiException catch (e) {
      if (_disposed) return null;

      if (e.isUnauthorized) {
        _resetLocalState(errorMessage: e.message);
        // Cegah event AuthSessionBus dari request 401 yang sama menghapus lastError
        // bila pengiriman broadcast stream selesai setelah blok catch ini.
        _suppressBusReset = true;
        scheduleMicrotask(() => _suppressBusReset = false);
        return null;
      }

      _lastError = e.message;
      _isSyncing = false;
      _safeNotify();
      return null;
    } catch (e) {
      if (_disposed) return null;

      _lastError = e.toString();
      _isSyncing = false;
      _safeNotify();
      return null;
    }
  }

  /// Mengosongkan seluruh state keranjang lokal (mis. saat sesi berakhir/logout).
  void resetLocalState() {
    _resetLocalState();
  }

  void _resetLocalState({String? errorMessage}) {
    if (_disposed) return;

    _cart = null;
    badgeCountNotifier.value = 0;
    _lastError = errorMessage;
    _isSyncing = false;
    _safeNotify();
  }

  void _safeNotify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _sessionSubscription.cancel();
    badgeCountNotifier.dispose();
    super.dispose();
  }
}
