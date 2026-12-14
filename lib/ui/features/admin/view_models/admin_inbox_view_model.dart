import 'package:flutter/foundation.dart';

import '../../../../data/repositories/admin_repository.dart';
import '../../../../domain/models/admin_models.dart';

/// Mengelola state Notifikasi Toko (A09) dan Chat Pembeli (A10 & A11).
class AdminInboxViewModel extends ChangeNotifier {
  AdminInboxViewModel({AdminRepository? repository})
      : _repository = repository ?? AdminRepository.shared {
    _repository.addListener(_onRepoChanged);
  }

  final AdminRepository _repository;

  bool get isSyncing => _repository.isSyncing;
  String? get lastError => _repository.lastError;

  Future<void> refreshData({bool force = true}) {
    return _repository.syncFromApi(force: force);
  }

  // --- State Notifikasi (A09) ---
  AdminNotificationFilter _notificationFilter = AdminNotificationFilter.semua;
  AdminNotificationFilter get notificationFilter => _notificationFilter;

  int get totalNotificationCount => _repository.notifications.length;
  int get unreadNotificationCount => _repository.unreadNotificationCount;

  List<AdminNotificationItem> get filteredNotifications {
    return _repository.notifications.where((item) {
      return switch (_notificationFilter) {
        AdminNotificationFilter.semua => true,
        AdminNotificationFilter.belumDibaca => !item.isRead,
        AdminNotificationFilter.stok => item.type == AdminNotificationType.stok,
        AdminNotificationFilter.pesanan =>
          item.type == AdminNotificationType.pesanan,
        AdminNotificationFilter.produk =>
          item.type == AdminNotificationType.produk,
      };
    }).toList(growable: false);
  }

  void setNotificationFilter(AdminNotificationFilter filter) {
    if (_notificationFilter == filter) return;
    _notificationFilter = filter;
    notifyListeners();
  }

  Future<void> markNotificationRead(String id) =>
      _repository.markNotificationReadAsync(id);
  Future<void> markAllNotificationsRead() =>
      _repository.markAllNotificationsReadAsync();
  Future<void> deleteNotification(String id) =>
      _repository.deleteNotificationAsync(id);

  // --- State Chat Pembeli (A10 & A11) ---
  AdminChatFilter _chatFilter = AdminChatFilter.semua;
  AdminChatFilter get chatFilter => _chatFilter;

  String _chatQuery = '';
  String get chatQuery => _chatQuery;

  int get unreadChatThreadCount =>
      _repository.chatThreads.where((t) => t.unreadCount > 0).length;

  List<AdminChatThread> get filteredChats {
    final query = _chatQuery.trim().toLowerCase();
    return _repository.chatThreads.where((thread) {
      switch (_chatFilter) {
        case AdminChatFilter.semua:
          break;
        case AdminChatFilter.belumDibaca:
          if (thread.unreadCount <= 0) return false;
        case AdminChatFilter.pesananAktif:
          if (!thread.hasActiveOrder) return false;
      }

      if (query.isNotEmpty) {
        final matchName = thread.buyerName.toLowerCase().contains(query);
        final matchOrder =
            (thread.orderId ?? '').toLowerCase().contains(query);
        final matchMsg = thread.lastMessage.toLowerCase().contains(query);
        if (!matchName && !matchOrder && !matchMsg) return false;
      }
      return true;
    }).toList(growable: false);
  }

  AdminChatThread? getThreadById(String threadId) =>
      _repository.getChatThreadById(threadId);

  AdminOrder? getOrderForThread(AdminChatThread thread) {
    if (thread.orderId == null) return null;
    return _repository.getOrderById(thread.orderId!);
  }

  void setChatFilter(AdminChatFilter filter) {
    if (_chatFilter == filter) return;
    _chatFilter = filter;
    notifyListeners();
  }

  void setChatQuery(String value) {
    _chatQuery = value;
    notifyListeners();
  }

  void markThreadRead(String threadId) =>
      _repository.markChatThreadRead(threadId);

  void sendReply(String threadId, String text) =>
      _repository.sendAdminReply(threadId: threadId, text: text);

  void _onRepoChanged() => notifyListeners();

  @override
  void dispose() {
    _repository.removeListener(_onRepoChanged);
    super.dispose();
  }
}