import 'package:flutter/foundation.dart';

import '../../domain/models/admin_models.dart';
import '../models/category_dto.dart';
import '../models/history_dto.dart';
import '../models/notification_dto.dart';
import '../models/product_dto.dart';
import '../services/api_client.dart';
import '../services/api_config.dart';
import '../services/catalog_api_service.dart';
import '../services/history_api_service.dart';
import '../services/notification_api_service.dart';

/// Repository terpusat dan reaktif untuk seluruh modul Admin Hakando (A01-A11).
class AdminRepository extends ChangeNotifier {
  AdminRepository({
    CatalogApiService? catalogApiService,
    NotificationApiService? notificationApiService,
    HistoryApiService? historyApiService,
    bool? enableRemoteApi,
    this._storeCategoryPrefix = 'hewan',
  })  : _providedCatalogApiService = catalogApiService,
        _providedNotificationApiService = notificationApiService,
        _providedHistoryApiService = historyApiService,
        _isRemoteEnabled = enableRemoteApi ?? ApiConfig.isConfigured {
    _categories = List<AdminCategory>.from(_seedCategories);
    _products = List<AdminProduct>.from(_seedProducts);
    _orders = _isRemoteEnabled
        ? <AdminOrder>[]
        : List<AdminOrder>.from(_seedOrders);
    _notifications = List<AdminNotificationItem>.from(_seedNotifications);
    _chatThreads = _isRemoteEnabled
        ? <AdminChatThread>[]
        : List<AdminChatThread>.from(_seedChatThreads);
    _activities = List<AdminActivityLog>.from(_seedActivities);
  }

  static final AdminRepository shared = AdminRepository();

  static const List<String> adminQuickReplies = [
    'Sedang dikemas',
    'Resi sudah diinput',
    'Stok tersedia',
  ];

  final CatalogApiService? _providedCatalogApiService;
  final NotificationApiService? _providedNotificationApiService;
  final HistoryApiService? _providedHistoryApiService;
  final bool _isRemoteEnabled;
  final String _storeCategoryPrefix;

  late final CatalogApiService _catalogApiService =
      _providedCatalogApiService ?? CatalogApiService();
  late final NotificationApiService _notificationApiService =
      _providedNotificationApiService ?? NotificationApiService();
  late final HistoryApiService _historyApiService =
      _providedHistoryApiService ?? HistoryApiService();

  late List<AdminCategory> _categories;
  late List<AdminProduct> _products;
  late List<AdminOrder> _orders;
  late List<AdminNotificationItem> _notifications;
  late List<AdminChatThread> _chatThreads;
  late List<AdminActivityLog> _activities;

  bool _isSyncing = false;
  String? _lastError;

  bool get isSyncing => _isSyncing;
  String? get lastError => _lastError;

  List<AdminCategory> get categories => List.unmodifiable(_categories);
  List<AdminProduct> get products => List.unmodifiable(_products);
  List<AdminOrder> get orders => List.unmodifiable(_orders);
  List<AdminNotificationItem> get notifications =>
      List.unmodifiable(_notifications);
  List<AdminChatThread> get chatThreads => List.unmodifiable(_chatThreads);
  List<AdminActivityLog> get activities => List.unmodifiable(_activities);

  // --- Ringkasan KPI (A01, A02, A04, A09, A10) ---
  int get activeProductCount =>
      _products.where((p) => p.isActive && p.stock > 0).length;

  int get lowStockCount => _products.where((p) => p.isLowStock).length;

  List<AdminProduct> get lowStockProducts =>
      _products.where((p) => p.isLowStock).toList(growable: false);

  int get activeCategoryCount =>
      _categories.where((c) => c.isActive).length;

  int get totalCategoryCount => _categories.length;

  int get pendingOrderCount =>
      _orders.where((o) => o.status == AdminOrderStatus.menunggu).length;

  int get packingOrderCount =>
      _orders.where((o) => o.status == AdminOrderStatus.dikemas).length;

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  int get unreadChatCount =>
      _chatThreads.fold(0, (sum, thread) => sum + thread.unreadCount);

  int productCountForCategory(String categoryId) {
    final directCount =
        _products.where((p) => p.categoryId == categoryId).length;
    final category = _categories.where((c) => c.id == categoryId).firstOrNull;
    return directCount + (category?.extraProductCount ?? 0);
  }

  AdminCategory? getCategoryById(String id) {
    return _categories.where((c) => c.id == id).firstOrNull;
  }

  AdminProduct? getProductById(String id) {
    return _products.where((p) => p.id == id).firstOrNull;
  }

  AdminOrder? getOrderById(String id) {
    return _orders.where((o) => o.id == id).firstOrNull;
  }

  AdminChatThread? getChatThreadById(String id) {
    return _chatThreads.where((t) => t.id == id).firstOrNull;
  }

  // --- CRUD Produk (A02, A06) ---
  void saveProduct({
    String? id,
    required String name,
    required String categoryId,
    required String sku,
    required int price,
    required int stock,
    required double weightKg,
    required String description,
    required bool isActive,
    String? imageName,
  }) {
    final categoryName = getCategoryById(categoryId)?.name ?? 'Umum';
    final cleanSku = sku.trim().isEmpty
        ? 'HK-PR-${(_products.length + 1).toString().padLeft(3, '0')}'
        : sku.trim().toUpperCase();

    if (id == null) {
      final created = AdminProduct(
        id: 'adm-prod-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        categoryId: categoryId,
        categoryName: categoryName,
        sku: cleanSku,
        price: price,
        stock: stock,
        weightKg: weightKg,
        description: description.trim(),
        isActive: isActive,
        imageName: imageName,
      );
      _products = [created, ..._products];
      _pushActivity('Tambah produk • ${created.name}');
    } else {
      _products = _products.map((item) {
        if (item.id != id) return item;
        return item.copyWith(
          name: name.trim(),
          categoryId: categoryId,
          categoryName: categoryName,
          sku: cleanSku,
          price: price,
          stock: stock,
          weightKg: weightKg,
          description: description.trim(),
          isActive: isActive,
          imageName: imageName,
        );
      }).toList();
      _pushActivity('Update produk • ${name.trim()}');
    }
    notifyListeners();
  }

  void updateProductStock(String productId, int newStock) {
    final safeStock = newStock < 0 ? 0 : newStock;
    String? targetName;
    _products = _products.map((item) {
      if (item.id != productId) return item;
      targetName = item.name;
      return item.copyWith(
        stock: safeStock,
        isActive: safeStock > 0 ? true : item.isActive,
      );
    }).toList();
    if (targetName != null) {
      _pushActivity('Atur stok ($safeStock) • $targetName');
      notifyListeners();
    }
  }

  void deleteProduct(String productId) {
    final target = getProductById(productId);
    if (target == null) return;
    _products = _products.where((item) => item.id != productId).toList();
    _pushActivity('Hapus produk • ${target.name}');
    notifyListeners();
  }

  // --- CRUD Kategori (A03, A07) ---
  void saveCategory({
    String? id,
    required String name,
    required String description,
    required bool isActive,
    String? imageName,
  }) {
    if (id == null) {
      final created = AdminCategory(
        id: 'cat-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        description: description.trim(),
        isActive: isActive,
        imageName: imageName,
      );
      _categories = [created, ..._categories];
      _pushActivity('Tambah kategori • ${created.name}');
    } else {
      _categories = _categories.map((item) {
        if (item.id != id) return item;
        return item.copyWith(
          name: name.trim(),
          description: description.trim(),
          isActive: isActive,
          imageName: imageName,
        );
      }).toList();
      _products = _products.map((product) {
        if (product.categoryId != id) return product;
        return product.copyWith(categoryName: name.trim());
      }).toList();
      _pushActivity('Update kategori • ${name.trim()}');
    }
    notifyListeners();
  }

  bool deleteCategory(String categoryId) {
    if (productCountForCategory(categoryId) > 0) return false;
    final target = getCategoryById(categoryId);
    if (target == null) return false;
    _categories = _categories.where((c) => c.id != categoryId).toList();
    _pushActivity('Hapus kategori • ${target.name}');
    notifyListeners();
    return true;
  }

  // --- Pengelolaan Pesanan (A04, A08) ---
  void confirmOrder(String orderId) {
    _orders = _orders.map((order) {
      if (order.id != orderId) return order;
      return order.copyWith(
        status: AdminOrderStatus.dikemas,
        paymentSubtitle: 'Pembayaran Terkonfirmasi',
      );
    }).toList();
    _pushActivity('Konfirmasi pesanan • $orderId');
    notifyListeners();
  }

  void shipOrder(String orderId, {required String trackingNumber}) {
    final trimmedResi = trackingNumber.trim();
    _orders = _orders.map((order) {
      if (order.id != orderId) return order;
      return order.copyWith(
        status: AdminOrderStatus.dikirim,
        trackingNumber:
            trimmedResi.isEmpty ? order.trackingNumber : trimmedResi,
        paymentSubtitle: order.courierName,
      );
    }).toList();
    _pushActivity('Kirim pesanan • $orderId');
    notifyListeners();
  }

  // --- Notifikasi Toko (A09) ---
  void markNotificationRead(String notificationId) {
    bool changed = false;
    _notifications = _notifications.map((item) {
      if (item.id != notificationId || item.isRead) return item;
      changed = true;
      return item.copyWith(isRead: true);
    }).toList();
    if (changed) notifyListeners();
  }

  void markAllNotificationsRead() {
    if (unreadNotificationCount == 0) return;
    _notifications =
        _notifications.map((item) => item.copyWith(isRead: true)).toList();
    notifyListeners();
  }

  void deleteNotification(String notificationId) {
    _notifications =
        _notifications.where((item) => item.id != notificationId).toList();
    notifyListeners();
  }

  // --- Chat Pembeli (A10, A11) ---
  void markChatThreadRead(String threadId) {
    bool changed = false;
    _chatThreads = _chatThreads.map((thread) {
      if (thread.id != threadId || thread.unreadCount == 0) return thread;
      changed = true;
      return thread.copyWith(unreadCount: 0);
    }).toList();
    if (changed) notifyListeners();
  }

  void sendAdminReply({required String threadId, required String text}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final now = DateTime.now();
    final timeLabel =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    _chatThreads = _chatThreads.map((thread) {
      if (thread.id != threadId) return thread;
      final nextMessages = [
        ...thread.messages,
        AdminChatMessage(
          id: 'adm-msg-${now.microsecondsSinceEpoch}',
          isFromAdmin: true,
          text: trimmed,
          timeLabel: timeLabel,
        ),
      ];
      return thread.copyWith(
        messages: List.unmodifiable(nextMessages),
        lastMessage: trimmed,
        lastTimeLabel: timeLabel,
        unreadCount: 0,
      );
    }).toList();

    notifyListeners();
  }

  // --- Sinkronisasi & Operasi Async Mola Store API ---

  /// Menyinkronkan kategori, produk, notifikasi, dan riwayat aktivitas dari API.
  Future<void> syncFromApi({bool force = false}) async {
    if (!_isRemoteEnabled) return;
    if (_isSyncing && !force) return;

    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    List<AdminCategory>? fetchedCategories;
    List<AdminProduct>? fetchedProducts;
    PaginatedNotificationsDto? fetchedNotifications;
    PaginatedHistoriesDto? fetchedHistories;

    try {
      await Future.wait<void>([
        () async {
          try {
            final allCategories = await _catalogApiService.getAllCategories();
            final storeCategories = CatalogApiService.filterStoreCategories(
              allCategories,
              storePrefix: _storeCategoryPrefix,
            );
            fetchedCategories = storeCategories.isEmpty
                ? const []
                : storeCategories.map(_mapCategoryDto).toList(growable: false);

            if (storeCategories.isEmpty) {
              fetchedProducts = const [];
              return;
            }

            final collectedProducts = <AdminProduct>[];
            final seenProductIds = <int>{};
            const maxPagesPerCategory = 5;

            for (final cat in storeCategories) {
              var page = 1;
              while (page <= maxPagesPerCategory) {
                final pageResult =
                    await _catalogApiService.getProductsByCategory(
                  cat.id,
                  page: page,
                );
                for (final dto in pageResult.items) {
                  if (seenProductIds.add(dto.id)) {
                    collectedProducts.add(
                      _mapProductDto(
                        dto,
                        fallbackCategoryId: cat.id.toString(),
                        fallbackCategoryName: cat.name,
                      ),
                    );
                  }
                }
                if (!pageResult.pagination.hasNextPage) {
                  break;
                }
                page++;
              }
            }

            fetchedProducts = List<AdminProduct>.unmodifiable(collectedProducts);
          } on ApiException catch (e) {
            _lastError ??= e.message;
          } catch (e) {
            _lastError ??= e.toString();
          }
        }(),
        () async {
          try {
            fetchedNotifications =
                await _notificationApiService.getNotifications();
          } on ApiException catch (e) {
            if (!e.isUnauthorized) {
              _lastError ??= e.message;
            }
          } catch (e) {
            _lastError ??= e.toString();
          }
        }(),
        () async {
          try {
            fetchedHistories = await _historyApiService.getHistories();
          } on ApiException catch (e) {
            if (!e.isUnauthorized) {
              _lastError ??= e.message;
            }
          } catch (e) {
            _lastError ??= e.toString();
          }
        }(),
      ]);

      if (fetchedCategories != null) {
        _categories = fetchedCategories!;
      }

      if (fetchedProducts != null) {
        _products = fetchedProducts!;
      }

      if (fetchedNotifications != null) {
        _notifications = fetchedNotifications!.items
            .map(_mapNotificationDto)
            .toList(growable: false);
      }

      if (fetchedHistories != null) {
        _activities = fetchedHistories!.items
            .map(_mapHistoryDto)
            .toList(growable: false);
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Menyimpan atau memperbarui kategori secara async melalui API (fallback lokal bila offline).
  Future<bool> saveCategoryAsync({
    String? id,
    required String name,
    String? slug,
    required String description,
    required bool isActive,
    String? imageName,
    String? imagePath,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final trimmedName = name.trim();
    final trimmedDesc = description.trim();
    final remoteId = id != null ? int.tryParse(id) : null;

    if (!_isRemoteEnabled || (id != null && remoteId == null)) {
      saveCategory(
        id: id,
        name: trimmedName,
        description: trimmedDesc,
        isActive: isActive,
        imageName: imageName,
      );
      return true;
    }

    _lastError = null;
    try {
      if (remoteId == null) {
        final dto = await _catalogApiService.createCategory(
          name: trimmedName,
          slug: slug,
          description: trimmedDesc,
          imagePath: imagePath,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
          isActive: isActive,
        );
        final created = _mapCategoryDto(
          dto,
          fallbackSlug: slug,
          fallbackDescription: trimmedDesc,
          fallbackImageName: imageName,
        );
        _categories = [created, ..._categories];
        _pushActivity('Tambah kategori • ${created.name}');
      } else {
        final existing = getCategoryById(id!);
        final dto = await _catalogApiService.updateCategory(
          remoteId,
          name: trimmedName,
          slug: slug,
          description: trimmedDesc,
          imagePath: imagePath,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
          isActive: isActive,
        );
        final updated = _mapCategoryDto(
          dto,
          fallbackSlug: slug ?? existing?.slug,
          fallbackDescription: trimmedDesc,
          fallbackExtraProductCount: existing?.extraProductCount,
          fallbackImageName: imageName ?? existing?.imageName,
          fallbackImageUrl: existing?.imageUrl,
        );
        var replaced = false;
        _categories = _categories.map((item) {
          if (item.id != id) return item;
          replaced = true;
          return updated;
        }).toList();
        if (!replaced) {
          _categories = [updated, ..._categories];
        }
        _products = _products.map((product) {
          if (product.categoryId != id) return product;
          return product.copyWith(categoryName: updated.name);
        }).toList();
        _pushActivity('Update kategori • ${updated.name}');
      }
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Menghapus kategori secara async dan mengembalikan `null` jika berhasil, atau pesan error.
  Future<String?> deleteCategoryAsync(String categoryId) async {
    final remoteId = int.tryParse(categoryId);
    if (!_isRemoteEnabled || remoteId == null) {
      final ok = deleteCategory(categoryId);
      return ok ? null : 'Kategori masih memiliki produk atau tidak ditemukan.';
    }

    _lastError = null;
    try {
      final target = getCategoryById(categoryId);
      await _catalogApiService.deleteCategory(remoteId);
      _categories = _categories.where((c) => c.id != categoryId).toList();
      _pushActivity('Hapus kategori • ${target?.name ?? categoryId}');
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return e.message;
    } catch (e) {
      final message = e.toString();
      _lastError = message;
      notifyListeners();
      return message;
    }
  }

  /// Menyimpan atau memperbarui produk secara async melalui API (fallback lokal bila offline).
  Future<bool> saveProductAsync({
    String? id,
    required String name,
    required String categoryId,
    String? slug,
    required String sku,
    required int price,
    required int stock,
    required double weightKg,
    required String description,
    required bool isActive,
    String? imageName,
    String? imagePath,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final trimmedName = name.trim();
    final trimmedDesc = description.trim();
    final resolvedSku = sku.trim().isEmpty
        ? 'HK-PR-${(_products.length + 1).toString().padLeft(3, '0')}'
        : sku.trim();
    final remoteId = id != null ? int.tryParse(id) : null;

    if (!_isRemoteEnabled || (id != null && remoteId == null)) {
      saveProduct(
        id: id,
        name: trimmedName,
        categoryId: categoryId,
        sku: resolvedSku,
        price: price,
        stock: stock,
        weightKg: weightKg,
        description: trimmedDesc,
        isActive: isActive,
        imageName: imageName,
      );
      return true;
    }

    final parsedCategoryId = int.tryParse(categoryId);
    final fallbackCategoryName = getCategoryById(categoryId)?.name ?? 'Umum';

    _lastError = null;
    try {
      if (remoteId == null) {
        final dto = await _catalogApiService.createProduct(
          categoryId: parsedCategoryId,
          name: trimmedName,
          slug: slug,
          sku: resolvedSku,
          description: trimmedDesc,
          price: price,
          stock: stock,
          weight: weightKg,
          imagePath: imagePath,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
          isActive: isActive,
        );
        final created = _mapProductDto(
          dto,
          fallbackCategoryId: categoryId,
          fallbackCategoryName: fallbackCategoryName,
          fallbackSlug: slug,
          fallbackSku: resolvedSku,
          fallbackWeightKg: weightKg,
          fallbackDescription: trimmedDesc,
          fallbackImageName: imageName,
        );
        _products = [created, ..._products];
        _pushActivity('Tambah produk • ${created.name}');
      } else {
        final existing = getProductById(id!);
        final dto = await _catalogApiService.updateProduct(
          remoteId,
          categoryId: parsedCategoryId,
          name: trimmedName,
          slug: slug,
          sku: resolvedSku,
          description: trimmedDesc,
          price: price,
          stock: stock,
          weight: weightKg,
          imagePath: imagePath,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
          isActive: isActive,
        );
        final updated = _mapProductDto(
          dto,
          fallbackCategoryId: categoryId,
          fallbackCategoryName: fallbackCategoryName,
          fallbackSlug: slug ?? existing?.slug,
          fallbackSku: resolvedSku,
          fallbackWeightKg: weightKg,
          fallbackDescription: trimmedDesc,
          fallbackImageName: imageName ?? existing?.imageName,
          fallbackImageUrl: existing?.imageUrl,
        );
        var replaced = false;
        _products = _products.map((item) {
          if (item.id != id) return item;
          replaced = true;
          return updated;
        }).toList();
        if (!replaced) {
          _products = [updated, ..._products];
        }
        _pushActivity('Update produk • ${updated.name}');
      }
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Memperbarui stok produk secara async melalui API (fallback lokal bila offline).
  Future<bool> updateProductStockAsync(String productId, int newStock) async {
    final safeStock = newStock < 0 ? 0 : newStock;
    final remoteId = int.tryParse(productId);
    if (!_isRemoteEnabled || remoteId == null) {
      updateProductStock(productId, safeStock);
      return true;
    }

    _lastError = null;
    try {
      final existing = getProductById(productId);
      final nextActive = safeStock > 0 ? true : existing?.isActive;
      final dto = await _catalogApiService.updateProduct(
        remoteId,
        stock: safeStock,
        isActive: nextActive,
      );
      final updated = _mapProductDto(
        dto,
        fallbackCategoryId: existing?.categoryId,
        fallbackCategoryName: existing?.categoryName,
        fallbackSlug: existing?.slug,
        fallbackSku: existing?.sku,
        fallbackWeightKg: existing?.weightKg,
        fallbackDescription: existing?.description,
        fallbackImageName: existing?.imageName,
        fallbackImageUrl: existing?.imageUrl,
      );
      _products = _products.map((item) {
        if (item.id != productId) return item;
        return updated;
      }).toList();
      _pushActivity('Atur stok (${updated.stock}) • ${updated.name}');
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Menghapus produk secara async melalui API (fallback lokal bila offline).
  Future<bool> deleteProductAsync(String productId) async {
    final remoteId = int.tryParse(productId);
    if (!_isRemoteEnabled || remoteId == null) {
      deleteProduct(productId);
      return true;
    }

    _lastError = null;
    try {
      final target = getProductById(productId);
      await _catalogApiService.deleteProduct(remoteId);
      _products = _products.where((item) => item.id != productId).toList();
      _pushActivity('Hapus produk • ${target?.name ?? productId}');
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Menandai satu notifikasi sebagai sudah dibaca secara async.
  Future<void> markNotificationReadAsync(String notificationId) async {
    final remoteId = int.tryParse(notificationId);
    if (!_isRemoteEnabled || remoteId == null) {
      markNotificationRead(notificationId);
      return;
    }

    _lastError = null;
    try {
      await _notificationApiService.markAsRead(remoteId);
      _notifications = _notifications.map((item) {
        if (item.id != notificationId) return item;
        return item.copyWith(isRead: true);
      }).toList();
      notifyListeners();
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
    }
  }

  /// Menandai seluruh notifikasi sebagai sudah dibaca secara async.
  Future<void> markAllNotificationsReadAsync() async {
    if (!_isRemoteEnabled) {
      markAllNotificationsRead();
      return;
    }

    _lastError = null;
    try {
      await _notificationApiService.markAllAsRead();
      _notifications =
          _notifications.map((item) => item.copyWith(isRead: true)).toList();
      notifyListeners();
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
    }
  }

  /// Menghapus satu notifikasi secara async.
  Future<void> deleteNotificationAsync(String notificationId) async {
    final remoteId = int.tryParse(notificationId);
    if (!_isRemoteEnabled || remoteId == null) {
      deleteNotification(notificationId);
      return;
    }

    _lastError = null;
    try {
      await _notificationApiService.deleteNotification(remoteId);
      _notifications =
          _notifications.where((item) => item.id != notificationId).toList();
      notifyListeners();
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
    }
  }

  AdminCategory _mapCategoryDto(
    CategoryDto dto, {
    String? fallbackSlug,
    String? fallbackDescription,
    int? fallbackExtraProductCount,
    String? fallbackImageName,
    String? fallbackImageUrl,
  }) {
    final cleanSlug = dto.slug.trim();
    return AdminCategory(
      id: dto.id.toString(),
      name: dto.name,
      slug: cleanSlug.isNotEmpty ? cleanSlug : fallbackSlug,
      description: dto.description ?? fallbackDescription ?? '',
      isActive: dto.isActive,
      extraProductCount: dto.productsCount ?? fallbackExtraProductCount ?? 0,
      imageName: dto.image ?? fallbackImageName,
      imageUrl: dto.imageUrl ?? fallbackImageUrl,
    );
  }

  AdminProduct _mapProductDto(
    ProductDto dto, {
    String? fallbackCategoryId,
    String? fallbackCategoryName,
    String? fallbackSlug,
    String? fallbackSku,
    double? fallbackWeightKg,
    String? fallbackDescription,
    String? fallbackImageName,
    String? fallbackImageUrl,
  }) {
    final resolvedCategoryId =
        dto.category?.id.toString() ?? fallbackCategoryId ?? '';
    final rawCategoryName = dto.category?.name.trim();
    final resolvedCategoryName =
        (rawCategoryName != null && rawCategoryName.isNotEmpty)
            ? rawCategoryName
            : (getCategoryById(resolvedCategoryId)?.name ??
                fallbackCategoryName ??
                'Umum');
    final cleanSlug = dto.slug.trim();
    final cleanSku = dto.sku.trim();

    return AdminProduct(
      id: dto.id.toString(),
      name: dto.name,
      slug: cleanSlug.isNotEmpty ? cleanSlug : fallbackSlug,
      categoryId: resolvedCategoryId,
      categoryName: resolvedCategoryName,
      sku: cleanSku.isNotEmpty ? cleanSku : (fallbackSku ?? ''),
      price: dto.priceInt,
      stock: dto.stock,
      weightKg: dto.weight ?? fallbackWeightKg ?? 0.0,
      description: dto.description ?? fallbackDescription ?? '',
      isActive: dto.isActive,
      imageName: dto.image ?? fallbackImageName,
      imageUrl: dto.imageUrl ?? fallbackImageUrl,
    );
  }

  AdminNotificationItem _mapNotificationDto(NotificationItemDto dto) {
    return AdminNotificationItem(
      id: dto.id.toString(),
      title: dto.title,
      body: dto.message,
      timeLabel: _formatRelativeTime(dto.createdAt),
      type: _mapNotificationType(dto.type),
      isRead: dto.isRead,
    );
  }

  AdminNotificationType _mapNotificationType(String rawType) {
    final lower = rawType.trim().toLowerCase();
    if (lower.contains('stok') || lower.contains('stock')) {
      return AdminNotificationType.stok;
    }
    if (lower.contains('pesanan') ||
        lower.contains('order') ||
        lower.contains('checkout') ||
        lower.contains('payment')) {
      return AdminNotificationType.pesanan;
    }
    return AdminNotificationType.produk;
  }

  AdminActivityLog _mapHistoryDto(HistoryItemDto dto) {
    final activity = dto.activity.trim();
    final description = dto.description.trim();
    final summary = (activity.isNotEmpty && description.isNotEmpty)
        ? '$activity • $description'
        : (description.isNotEmpty ? description : activity);

    return AdminActivityLog(
      id: dto.id.toString(),
      summary: summary.isNotEmpty ? summary : 'Aktivitas #${dto.id}',
      timeLabel: _formatRelativeTime(dto.createdAt),
    );
  }

  static String _formatRelativeTime(DateTime? dateTime) {
    if (dateTime == null) return 'Baru saja';
    final local = dateTime.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inHours < 1) return '${diff.inMinutes} mnt lalu';
    if (diff.inDays < 1) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${local.day} ${months[local.month - 1]}';
  }

  void _pushActivity(String summary) {
    _activities = [
      AdminActivityLog(
        id: 'act-${DateTime.now().microsecondsSinceEpoch}',
        summary: summary,
        timeLabel: 'Baru saja',
      ),
      ..._activities,
    ];
  }

  // --- Data Seed sesuai referensi desain A01-A11 ---
  static const List<AdminCategory> _seedCategories = [
    AdminCategory(
      id: 'cat-makanan-kucing',
      name: 'Makanan Kucing',
      description: 'Nutrisi harian & snack sehat',
      isActive: true,
      extraProductCount: 12,
    ),
    AdminCategory(
      id: 'cat-makanan-anjing',
      name: 'Makanan Anjing',
      description: 'Kibble & wet food bernutrisi',
      isActive: true,
      extraProductCount: 10,
    ),
    AdminCategory(
      id: 'cat-kebersihan',
      name: 'Pasir & Kebersihan',
      description: 'Pasir gumpal, serok & sampo',
      isActive: true,
      extraProductCount: 8,
    ),
    AdminCategory(
      id: 'cat-aksesoris',
      name: 'Aksesoris',
      description: 'Kalung lonceng, harness & mainan',
      isActive: true,
      extraProductCount: 4,
    ),
    AdminCategory(
      id: 'cat-promo',
      name: 'Koleksi Promo',
      description: 'Etalase promo musiman toko',
      isActive: false,
      extraProductCount: 0,
    ),
  ];

  static const List<AdminProduct> _seedProducts = [
    AdminProduct(
      id: 'adm-prod-1',
      name: 'Royal Canin Hair & Skin 2kg',
      categoryId: 'cat-makanan-kucing',
      categoryName: 'Makanan Kucing',
      sku: 'HK-FD-001',
      price: 245000,
      stock: 25,
      weightKg: 2.0,
      description:
          'Formula nutrisi lengkap menjaga bulu sehat & berkilau untuk kucing dewasa.',
      isActive: true,
    ),
    AdminProduct(
      id: 'adm-prod-2',
      name: 'Pasir Kucing Bentonite 10L',
      categoryId: 'cat-kebersihan',
      categoryName: 'Kebersihan',
      sku: 'HK-LT-004',
      price: 68000,
      stock: 2,
      weightKg: 10.0,
      description:
          'Pasir bentonite gumpal cepat dengan kontrol bau tahan lama dan minim debu.',
      isActive: true,
    ),
    AdminProduct(
      id: 'adm-prod-3',
      name: 'Kalung Kucing Lonceng',
      categoryId: 'cat-aksesoris',
      categoryName: 'Aksesoris',
      sku: 'HK-AC-012',
      price: 28000,
      stock: 4,
      weightKg: 0.1,
      description:
          'Kalung kulit lembut dengan lonceng ringan dan pengait pengaman.',
      isActive: true,
    ),
    AdminProduct(
      id: 'adm-prod-4',
      name: 'Kalung Kucing Lonceng Kulit',
      categoryId: 'cat-aksesoris',
      categoryName: 'Aksesoris',
      sku: 'HK-AC-013',
      price: 28000,
      stock: 0,
      weightKg: 0.1,
      description:
          'Edisi kulit sintetis premium untuk kucing dan anak anjing kecil.',
      isActive: false,
    ),
    AdminProduct(
      id: 'adm-prod-5',
      name: 'Whiskas Tuna Dewasa 1.2kg',
      categoryId: 'cat-makanan-kucing',
      categoryName: 'Makanan Kucing',
      sku: 'HK-FD-008',
      price: 72000,
      stock: 32,
      weightKg: 1.2,
      description:
          'Kibble renyah rasa ikan tuna kaya omega 3 & 6 untuk energi harian.',
      isActive: true,
    ),
    AdminProduct(
      id: 'adm-prod-6',
      name: 'Pedigree Beef & Veg 1.5kg',
      categoryId: 'cat-makanan-anjing',
      categoryName: 'Makanan Anjing',
      sku: 'HK-DG-003',
      price: 89000,
      stock: 19,
      weightKg: 1.5,
      description:
          'Nutrisi lengkap anjing dewasa dengan daging sapi dan sayuran pilihan.',
      isActive: true,
    ),
  ];

  static const List<AdminOrder> _seedOrders = [
    AdminOrder(
      id: '#HK-2026-0142',
      timeLabel: '10:24',
      fullDateLabel: '13 Des 2026, 10:24 WIB',
      buyerName: 'Budi Santoso',
      buyerPhone: '0812-3456-7890',
      paymentSubtitle: 'QRIS Lunas',
      shippingAddress:
          'Jl. Melati No. 18, Condongcatur, Sleman, Yogyakarta 55283',
      courierName: 'JNE Reguler',
      trackingNumber: 'JNE-008912345882',
      shippingCost: 17000,
      totalAmount: 290000,
      status: AdminOrderStatus.dikemas,
      chatThreadId: 'chat-budi',
      items: [
        AdminOrderItem(
          productName: 'Royal Canin Hair & Skin 2kg',
          quantity: 1,
          unitPrice: 245000,
        ),
        AdminOrderItem(
          productName: 'Kalung Kucing Lonceng Kulit',
          quantity: 1,
          unitPrice: 28000,
        ),
      ],
    ),
    AdminOrder(
      id: '#HK-2026-0141',
      timeLabel: '09:15',
      fullDateLabel: '13 Des 2026, 09:15 WIB',
      buyerName: 'Siti Aminah',
      buyerPhone: '0813-7788-1122',
      paymentSubtitle: 'Menunggu Bayar',
      shippingAddress:
          'Jl. Teuku Umar No. 45, Kedaton, Bandar Lampung 35141',
      courierName: 'SiCepat Reguler',
      trackingNumber: '',
      shippingCost: 12000,
      totalAmount: 136000,
      status: AdminOrderStatus.menunggu,
      chatThreadId: 'chat-siti',
      items: [
        AdminOrderItem(
          productName: 'Pasir Bentonite 10L',
          quantity: 2,
          unitPrice: 68000,
        ),
      ],
    ),
    AdminOrder(
      id: '#HK-2026-0139',
      timeLabel: 'Kemarin',
      fullDateLabel: '12 Des 2026, 15:40 WIB',
      buyerName: 'Raka Pratama',
      buyerPhone: '0821-4455-9900',
      paymentSubtitle: 'JNE Reguler',
      shippingAddress:
          'Jl. Z.A. Pagar Alam No. 21, Rajabasa, Bandar Lampung 35144',
      courierName: 'JNE Reguler',
      trackingNumber: 'JNE-008912340119',
      shippingCost: 15000,
      totalAmount: 43000,
      status: AdminOrderStatus.dikirim,
      chatThreadId: 'chat-raka',
      items: [
        AdminOrderItem(
          productName: 'Kalung Kucing Lonceng Kulit',
          quantity: 1,
          unitPrice: 28000,
        ),
      ],
    ),
  ];

  static const List<AdminNotificationItem> _seedNotifications = [
    AdminNotificationItem(
      id: 'notif-1',
      title: 'Stok Menipis: Pasir Kucing 10L',
      body: 'Tersisa 2 unit di gudang. Segera perbarui stok.',
      timeLabel: '5 menit yang lalu',
      type: AdminNotificationType.stok,
      isRead: false,
    ),
    AdminNotificationItem(
      id: 'notif-2',
      title: 'Pesanan Baru #HK-2026-0142',
      body: 'Budi Santoso memesan 2 item via QRIS Lunas.',
      timeLabel: '22 menit yang lalu',
      type: AdminNotificationType.pesanan,
      isRead: false,
    ),
    AdminNotificationItem(
      id: 'notif-3',
      title: 'Stok Menipis: Kalung Kucing',
      body: 'Tersisa 4 unit di gudang untuk SKU HK-AC-012.',
      timeLabel: '1 jam yang lalu',
      type: AdminNotificationType.stok,
      isRead: false,
    ),
    AdminNotificationItem(
      id: 'notif-4',
      title: 'Produk Berhasil Diperbarui',
      body: 'Royal Canin Hair & Skin 2kg diperbarui oleh Admin.',
      timeLabel: 'Kemarin, 16:40',
      type: AdminNotificationType.produk,
      isRead: true,
    ),
  ];

  static const List<AdminChatThread> _seedChatThreads = [
    AdminChatThread(
      id: 'chat-budi',
      buyerName: 'Budi Santoso',
      badgeLabel: '#0142',
      orderId: '#HK-2026-0142',
      lastMessage: 'Pesanan #HK-2026-0142 kapan dikirim?',
      lastTimeLabel: '10:25',
      unreadCount: 1,
      isOnline: true,
      messages: [
        AdminChatMessage(
          id: 'cm-1',
          isFromAdmin: false,
          text: 'Halo min, pesanan #HK-2026-0142 kapan dikirim ya?',
          timeLabel: '10:25',
        ),
        AdminChatMessage(
          id: 'cm-2',
          isFromAdmin: true,
          text:
              'Halo Kak Budi! Pesanan sedang kami kemas dan siap dijemput kurir sore ini.',
          timeLabel: '10:27',
        ),
        AdminChatMessage(
          id: 'cm-3',
          isFromAdmin: false,
          text: 'Baik min, mohon infokan nomor resinya jika sudah dikirim ya.',
          timeLabel: '10:28',
        ),
      ],
    ),
    AdminChatThread(
      id: 'chat-siti',
      buyerName: 'Siti Aminah',
      badgeLabel: 'Pembeli',
      orderId: '#HK-2026-0141',
      lastMessage: 'Kak, pasir bentonite 10L ready 2 karung?',
      lastTimeLabel: '09:42',
      unreadCount: 1,
      isOnline: true,
      messages: [
        AdminChatMessage(
          id: 'cm-s1',
          isFromAdmin: false,
          text: 'Kak, pasir bentonite 10L ready 2 karung?',
          timeLabel: '09:42',
        ),
      ],
    ),
    AdminChatThread(
      id: 'chat-raka',
      buyerName: 'Raka Pratama',
      badgeLabel: '#0139',
      orderId: '#HK-2026-0139',
      lastMessage: 'Terima kasih min, paket sudah sampai!',
      lastTimeLabel: 'Kemarin',
      unreadCount: 0,
      isOnline: true,
      messages: [
        AdminChatMessage(
          id: 'cm-r1',
          isFromAdmin: false,
          text: 'Terima kasih min, paket sudah sampai!',
          timeLabel: 'Kemarin',
        ),
      ],
    ),
    AdminChatThread(
      id: 'chat-dewi',
      buyerName: 'Dewi Lestari',
      badgeLabel: 'Pembeli',
      lastMessage: 'Bisa ubah varian rasa salmon ya min?',
      lastTimeLabel: '11 Des',
      unreadCount: 0,
      isOnline: true,
      messages: [
        AdminChatMessage(
          id: 'cm-d1',
          isFromAdmin: false,
          text: 'Bisa ubah varian rasa salmon ya min?',
          timeLabel: '11 Des',
        ),
      ],
    ),
  ];

  static const List<AdminActivityLog> _seedActivities = [
    AdminActivityLog(
      id: 'act-1',
      summary: 'Tambah produk • Royal Canin 2kg',
      timeLabel: '10 mnt lalu',
    ),
    AdminActivityLog(
      id: 'act-2',
      summary: 'Update kategori • Makanan Kucing',
      timeLabel: '1 jam lalu',
    ),
  ];
}