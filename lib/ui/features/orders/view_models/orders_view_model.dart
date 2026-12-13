import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/order_repository.dart';
import '../../../../domain/models/transaction_models.dart';

/// ViewModel untuk layar 07 - Pesanan.
class OrdersViewModel extends ChangeNotifier {
  OrdersViewModel({
    OrderRepository? orderRepository,
    CatalogRepository? catalogRepository,
    ChatRepository? chatRepository,
    OrderStatus? initialFilter,
  })  : _orderRepository = orderRepository ?? OrderRepository.shared,
        _catalogRepository = catalogRepository ?? CatalogRepository.shared,
        _chatRepository = chatRepository ?? ChatRepository.shared,
        _selectedFilter = initialFilter {
    _orderRepository.ordersListenable.addListener(notifyListeners);
    _catalogRepository.cartCountListenable.addListener(notifyListeners);
    _chatRepository.threadsListenable.addListener(notifyListeners);
  }

  final OrderRepository _orderRepository;
  final CatalogRepository _catalogRepository;
  final ChatRepository _chatRepository;

  OrderStatus? _selectedFilter;

  OrderStatus? get selectedFilter => _selectedFilter;

  int get cartCount => _catalogRepository.cartCount;

  bool get hasUnreadChat => _chatRepository.totalUnreadCount > 0;

  List<OrderRecord> get orders =>
      _orderRepository.filterByStatus(_selectedFilter);

  void selectFilter(OrderStatus? status) {
    if (_selectedFilter == status) return;
    _selectedFilter = status;
    notifyListeners();
  }

  void payOrder(String orderId) {
    _orderRepository.payOrder(orderId);
  }

  void confirmDelivered(String orderId) {
    _orderRepository.markOrderDelivered(orderId);
  }

  void submitReview(String orderId) {
    _orderRepository.markOrderReviewed(orderId);
  }

  void reorderItems(OrderRecord order) {
    for (final item in order.items) {
      _catalogRepository.addToCart(
        product: item.product,
        variant: item.variant,
        quantity: item.quantity,
      );
    }
  }

  @override
  void dispose() {
    _orderRepository.ordersListenable.removeListener(notifyListeners);
    _catalogRepository.cartCountListenable.removeListener(notifyListeners);
    _chatRepository.threadsListenable.removeListener(notifyListeners);
    super.dispose();
  }
}
