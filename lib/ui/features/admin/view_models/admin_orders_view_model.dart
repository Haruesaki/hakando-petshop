import 'package:flutter/foundation.dart';

import '../../../../data/repositories/admin_repository.dart';
import '../../../../domain/models/admin_models.dart';

/// Mengelola filter status, konfirmasi, dan pengiriman pesanan Admin (A04 & A08).
class AdminOrdersViewModel extends ChangeNotifier {
  AdminOrdersViewModel({AdminRepository? repository})
      : _repository = repository ?? AdminRepository.shared {
    _repository.addListener(_onRepoChanged);
  }

  final AdminRepository _repository;

  AdminOrderStatus? _selectedStatus;
  AdminOrderStatus? get selectedStatus => _selectedStatus;

  int get unreadChatCount => _repository.unreadChatCount;
  int get unreadNotificationCount => _repository.unreadNotificationCount;
  int get pendingCount => _repository.pendingOrderCount;
  int get packingCount => _repository.packingOrderCount;

  List<AdminOrder> get filteredOrders {
    if (_selectedStatus == null) return _repository.orders;
    return _repository.orders
        .where((order) => order.status == _selectedStatus)
        .toList(growable: false);
  }

  AdminOrder? getOrderById(String id) => _repository.getOrderById(id);

  void selectStatus(AdminOrderStatus? status) {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    notifyListeners();
  }

  void confirmOrder(String orderId) => _repository.confirmOrder(orderId);

  void shipOrder(String orderId, {required String trackingNumber}) {
    _repository.shipOrder(orderId, trackingNumber: trackingNumber);
  }

  void _onRepoChanged() => notifyListeners();

  @override
  void dispose() {
    _repository.removeListener(_onRepoChanged);
    super.dispose();
  }
}