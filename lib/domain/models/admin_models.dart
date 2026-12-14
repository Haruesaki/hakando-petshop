import 'catalog_models.dart';

/// Status produk pada etalase Admin Hakando.
enum AdminProductStatus {
  aktif('Aktif'),
  stokTipis('Stok Tipis'),
  nonaktif('Nonaktif');

  const AdminProductStatus(this.label);
  final String label;
}

/// Filter chip pada layar A02 - Kelola Produk.
enum AdminProductFilter {
  semua('Semua'),
  aktif('Aktif'),
  stokTipis('Stok Tipis'),
  nonaktif('Nonaktif');

  const AdminProductFilter(this.label);
  final String label;
}

/// Entitas produk untuk pengelolaan inventaris Admin (A01, A02, A06).
class AdminProduct {
  const AdminProduct({
    required this.id,
    required this.name,
    this.slug,
    required this.categoryId,
    required this.categoryName,
    required this.sku,
    required this.price,
    required this.stock,
    required this.weightKg,
    required this.description,
    this.isActive = true,
    this.imageName,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String? slug;
  final String categoryId;
  final String categoryName;
  final String sku;
  final int price;
  final int stock;
  final double weightKg;
  final String description;
  final bool isActive;
  final String? imageName;
  final String? imageUrl;

  bool get isLowStock => isActive && stock > 0 && stock <= 5;

  AdminProductStatus get status {
    if (!isActive || stock <= 0) return AdminProductStatus.nonaktif;
    if (stock <= 5) return AdminProductStatus.stokTipis;
    return AdminProductStatus.aktif;
  }

  String get formattedPrice => formatRupiah(price);

  String get formattedWeight {
    if (weightKg == weightKg.roundToDouble()) {
      return '${weightKg.toInt()} kg';
    }
    return '$weightKg kg';
  }

  AdminProduct copyWith({
    String? name,
    String? slug,
    String? categoryId,
    String? categoryName,
    String? sku,
    int? price,
    int? stock,
    double? weightKg,
    String? description,
    bool? isActive,
    String? imageName,
    String? imageUrl,
  }) {
    return AdminProduct(
      id: id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      sku: sku ?? this.sku,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      weightKg: weightKg ?? this.weightKg,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      imageName: imageName ?? this.imageName,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}

/// Entitas kategori produk untuk A03 - Kelola Kategori & A07 - Form Kategori.
class AdminCategory {
  const AdminCategory({
    required this.id,
    required this.name,
    this.slug,
    required this.description,
    this.isActive = true,
    this.extraProductCount = 0,
    this.imageName,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String? slug;
  final String description;
  final bool isActive;
  final int extraProductCount;
  final String? imageName;
  final String? imageUrl;

  AdminCategory copyWith({
    String? name,
    String? slug,
    String? description,
    bool? isActive,
    int? extraProductCount,
    String? imageName,
    String? imageUrl,
  }) {
    return AdminCategory(
      id: id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      extraProductCount: extraProductCount ?? this.extraProductCount,
      imageName: imageName ?? this.imageName,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}

/// Status pesanan dari sudut pandang Admin (A04 & A08).
enum AdminOrderStatus {
  menunggu('Menunggu'),
  dikemas('Dikemas'),
  dikirim('Dikirim'),
  selesai('Selesai');

  const AdminOrderStatus(this.label);
  final String label;
}

/// Item produk dalam satu pesanan Admin.
class AdminOrderItem {
  const AdminOrderItem({
    required this.productName,
    required this.quantity,
    required this.unitPrice,
  });

  final String productName;
  final int quantity;
  final int unitPrice;

  int get lineTotal => quantity * unitPrice;

  String get formattedUnitPrice => formatRupiah(unitPrice);
  String get formattedLineTotal => formatRupiah(lineTotal);
}

/// Entitas pesanan pelanggan pada A04 - Kelola Pesanan & A08 - Detail Pesanan.
class AdminOrder {
  const AdminOrder({
    required this.id,
    required this.timeLabel,
    required this.fullDateLabel,
    required this.buyerName,
    required this.buyerPhone,
    required this.paymentSubtitle,
    required this.shippingAddress,
    required this.courierName,
    required this.trackingNumber,
    required this.shippingCost,
    required this.totalAmount,
    required this.status,
    required this.items,
    required this.chatThreadId,
  });

  final String id;
  final String timeLabel;
  final String fullDateLabel;
  final String buyerName;
  final String buyerPhone;
  final String paymentSubtitle;
  final String shippingAddress;
  final String courierName;
  final String trackingNumber;
  final int shippingCost;
  final int totalAmount;
  final AdminOrderStatus status;
  final List<AdminOrderItem> items;
  final String chatThreadId;

  String get shortOrderTag {
    final parts = id.split('-');
    return parts.isNotEmpty ? '#${parts.last}' : id;
  }

  String get summaryProductTitle {
    if (items.isEmpty) return 'Pesanan Hakando';
    final first = items.first;
    if (items.length > 1) {
      return '${first.productName} (+${items.length - 1} item lainnya)';
    }
    if (first.quantity > 1) {
      return '${first.productName} (x${first.quantity})';
    }
    return first.productName;
  }

  String get compactChatSubtitle {
    if (items.isEmpty) return formatRupiah(totalAmount);
    final first = items.first;
    final itemText = items.length > 1
        ? '${first.productName} (+${items.length - 1} item)'
        : first.productName;
    return '$itemText • ${formatRupiah(totalAmount)}';
  }

  String get formattedTotal => formatRupiah(totalAmount);
  String get formattedShippingCost => formatRupiah(shippingCost);

  AdminOrder copyWith({
    AdminOrderStatus? status,
    String? trackingNumber,
    String? paymentSubtitle,
  }) {
    return AdminOrder(
      id: id,
      timeLabel: timeLabel,
      fullDateLabel: fullDateLabel,
      buyerName: buyerName,
      buyerPhone: buyerPhone,
      paymentSubtitle: paymentSubtitle ?? this.paymentSubtitle,
      shippingAddress: shippingAddress,
      courierName: courierName,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      shippingCost: shippingCost,
      totalAmount: totalAmount,
      status: status ?? this.status,
      items: items,
      chatThreadId: chatThreadId,
    );
  }
}

/// Jenis notifikasi toko pada A09 - Notifikasi Toko.
enum AdminNotificationType {
  stok('Stok'),
  pesanan('Pesanan'),
  produk('Produk');

  const AdminNotificationType(this.label);
  final String label;
}

/// Filter chip pada layar A09 - Notifikasi Toko.
enum AdminNotificationFilter {
  semua('Semua'),
  belumDibaca('Belum Dibaca'),
  stok('Stok'),
  pesanan('Pesanan'),
  produk('Produk');

  const AdminNotificationFilter(this.label);
  final String label;
}

/// Entitas notifikasi toko Admin.
class AdminNotificationItem {
  const AdminNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.type,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final String timeLabel;
  final AdminNotificationType type;
  final bool isRead;

  AdminNotificationItem copyWith({bool? isRead}) {
    return AdminNotificationItem(
      id: id,
      title: title,
      body: body,
      timeLabel: timeLabel,
      type: type,
      isRead: isRead ?? this.isRead,
    );
  }
}

/// Filter chip pada layar A10 - Daftar Chat Pembeli.
enum AdminChatFilter {
  semua('Semua'),
  belumDibaca('Belum Dibaca'),
  pesananAktif('Pesanan Aktif');

  const AdminChatFilter(this.label);
  final String label;
}

/// Pesan dalam percakapan Admin <-> Pembeli (A11).
class AdminChatMessage {
  const AdminChatMessage({
    required this.id,
    required this.isFromAdmin,
    required this.text,
    required this.timeLabel,
  });

  final String id;
  final bool isFromAdmin;
  final String text;
  final String timeLabel;
}

/// Percakapan pembeli pada layar A10 & A11.
class AdminChatThread {
  const AdminChatThread({
    required this.id,
    required this.buyerName,
    required this.badgeLabel,
    required this.lastMessage,
    required this.lastTimeLabel,
    required this.unreadCount,
    required this.isOnline,
    required this.messages,
    this.orderId,
  });

  final String id;
  final String buyerName;
  final String badgeLabel;
  final String lastMessage;
  final String lastTimeLabel;
  final int unreadCount;
  final bool isOnline;
  final List<AdminChatMessage> messages;
  final String? orderId;

  bool get hasActiveOrder => orderId != null && orderId!.isNotEmpty;

  AdminChatThread copyWith({
    String? lastMessage,
    String? lastTimeLabel,
    int? unreadCount,
    List<AdminChatMessage>? messages,
  }) {
    return AdminChatThread(
      id: id,
      buyerName: buyerName,
      badgeLabel: badgeLabel,
      lastMessage: lastMessage ?? this.lastMessage,
      lastTimeLabel: lastTimeLabel ?? this.lastTimeLabel,
      unreadCount: unreadCount ?? this.unreadCount,
      isOnline: isOnline,
      messages: messages ?? this.messages,
      orderId: orderId,
    );
  }
}

/// Catatan aktivitas terbaru admin (A01 & A05).
class AdminActivityLog {
  const AdminActivityLog({
    required this.id,
    required this.summary,
    required this.timeLabel,
  });

  final String id;
  final String summary;
  final String timeLabel;
}