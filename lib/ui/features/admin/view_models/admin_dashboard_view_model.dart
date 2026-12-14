import 'package:flutter/foundation.dart';

import '../../../../data/repositories/admin_repository.dart';
import '../../../../domain/models/admin_models.dart';

/// Mengelola state KPI, stok menipis, dan aktivitas untuk A01 - Beranda Admin.
class AdminDashboardViewModel extends ChangeNotifier {
  AdminDashboardViewModel({AdminRepository? repository})
      : _repository = repository ?? AdminRepository.shared {
    _repository.addListener(_onRepoChanged);
  }

  final AdminRepository _repository;

  bool get isSyncing => _repository.isSyncing;
  String? get lastError => _repository.lastError;

  int get activeProductCount => _repository.activeProductCount;
  int get lowStockCount => _repository.lowStockCount;
  int get totalCategoryCount => _repository.totalCategoryCount;
  int get packingOrderCount => _repository.packingOrderCount;
  int get unreadChatCount => _repository.unreadChatCount;
  int get unreadNotificationCount => _repository.unreadNotificationCount;

  List<AdminProduct> get lowStockProducts => _repository.lowStockProducts;
  List<AdminActivityLog> get recentActivities =>
      _repository.activities.take(3).toList(growable: false);

  Future<void> refreshData({bool force = true}) {
    return _repository.syncFromApi(force: force);
  }

  Future<bool> updateStock(String productId, int newStock) {
    return _repository.updateProductStockAsync(productId, newStock);
  }

  void _onRepoChanged() => notifyListeners();

  @override
  void dispose() {
    _repository.removeListener(_onRepoChanged);
    super.dispose();
  }
}