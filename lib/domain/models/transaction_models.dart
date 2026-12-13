import 'catalog_models.dart';

/// Status siklus pesanan pelanggan Hakando.
enum OrderStatus {
  belumBayar('Belum Bayar'),
  dikemas('Dikemas'),
  dikirim('Dikirim'),
  selesai('Selesai');

  const OrderStatus(this.label);
  final String label;
}

/// Item produk yang tersimpan di dalam keranjang belanja.
class CartItem {
  const CartItem({
    required this.product,
    required this.variant,
    required this.quantity,
    this.isSelected = true,
  });

  final ProductItem product;
  final String variant;
  final int quantity;
  final bool isSelected;

  String get key => '${product.id}::$variant';

  int get lineTotal => product.price * quantity;

  String get formattedLineTotal => formatRupiah(lineTotal);

  CartItem copyWith({
    int? quantity,
    bool? isSelected,
  }) {
    return CartItem(
      product: product,
      variant: variant,
      quantity: quantity ?? this.quantity,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}

/// Voucher diskon promo untuk keranjang & checkout.
class PromoVoucher {
  const PromoVoucher({
    required this.code,
    required this.title,
    required this.description,
    required this.discountAmount,
    required this.minSpend,
  });

  final String code;
  final String title;
  final String description;
  final int discountAmount;
  final int minSpend;

  String get formattedDiscount => '−${formatRupiah(discountAmount)}';
}

/// Alamat pengiriman milik pelanggan pada halaman Checkout.
class ShippingAddress {
  const ShippingAddress({
    required this.id,
    required this.recipientName,
    required this.phone,
    required this.fullAddress,
    this.isPrimary = false,
  });

  final String id;
  final String recipientName;
  final String phone;
  final String fullAddress;
  final bool isPrimary;

  String get recipientSummary => '$recipientName • $phone';
}

/// Pilihan kurir dan ongkos kirim pada halaman Checkout.
class ShippingOption {
  const ShippingOption({
    required this.id,
    required this.name,
    required this.etaLabel,
    required this.cost,
  });

  final String id;
  final String name;
  final String etaLabel;
  final int cost;

  String get formattedCost => formatRupiah(cost);
}

/// Pilihan metode pembayaran pada halaman Checkout.
class PaymentMethodOption {
  const PaymentMethodOption({
    required this.id,
    required this.label,
    required this.subtitle,
  });

  final String id;
  final String label;
  final String subtitle;
}

/// Ringkasan item barang di dalam riwayat/detail pesanan.
class OrderItemSummary {
  const OrderItemSummary({
    required this.product,
    required this.variant,
    required this.quantity,
    required this.unitPrice,
  });

  final ProductItem product;
  final String variant;
  final int quantity;
  final int unitPrice;

  int get lineTotal => unitPrice * quantity;
}

/// Entitas pesanan pelanggan untuk layar 07 - Pesanan.
class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.dateLabel,
    required this.status,
    required this.items,
    required this.totalAmount,
    required this.shippingMethodName,
    required this.paymentMethodLabel,
    required this.trackingCode,
    this.shippingAddressLabel = '',
    this.hasReviewed = false,
  });

  final String id;
  final String dateLabel;
  final OrderStatus status;
  final List<OrderItemSummary> items;
  final int totalAmount;
  final String shippingMethodName;
  final String paymentMethodLabel;
  final String trackingCode;
  final String shippingAddressLabel;
  final bool hasReviewed;

  String get formattedTotal => formatRupiah(totalAmount);

  int get totalItemCount => items.fold(0, (sum, item) => sum + item.quantity);

  OrderRecord copyWith({
    OrderStatus? status,
    bool? hasReviewed,
  }) {
    return OrderRecord(
      id: id,
      dateLabel: dateLabel,
      status: status ?? this.status,
      items: items,
      totalAmount: totalAmount,
      shippingMethodName: shippingMethodName,
      paymentMethodLabel: paymentMethodLabel,
      trackingCode: trackingCode,
      shippingAddressLabel: shippingAddressLabel,
      hasReviewed: hasReviewed ?? this.hasReviewed,
    );
  }
}
