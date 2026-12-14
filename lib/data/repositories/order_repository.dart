import 'package:flutter/foundation.dart';

import '../../domain/models/transaction_models.dart';
import '../services/api_config.dart';
import 'catalog_repository.dart';

/// Repository lokal untuk mengelola riwayat & perubahan status pesanan sesi frontend.
class OrderRepository {
  OrderRepository({
    List<OrderRecord>? initialOrders,
    CatalogRepository? catalogRepository,
    bool? enableRemoteApi,
  }) : ordersListenable = ValueNotifier<List<OrderRecord>>(
          List.unmodifiable(
            _resolveInitialOrders(
              initialOrders: initialOrders,
              catalogRepository: catalogRepository,
              enableRemoteApi: enableRemoteApi,
            ),
          ),
        );

  static List<OrderRecord> _resolveInitialOrders({
    List<OrderRecord>? initialOrders,
    CatalogRepository? catalogRepository,
    bool? enableRemoteApi,
  }) {
    if (initialOrders != null) return initialOrders;
    final isRemote = enableRemoteApi ?? ApiConfig.isConfigured;
    if (isRemote) return const <OrderRecord>[];
    return _seedDefaultOrders(catalogRepository ?? CatalogRepository.shared);
  }

  static final OrderRepository shared = OrderRepository();

  final ValueNotifier<List<OrderRecord>> ordersListenable;

  List<OrderRecord> get orders => ordersListenable.value;

  List<OrderRecord> filterByStatus(OrderStatus? status) {
    if (status == null) return orders;
    return orders.where((o) => o.status == status).toList(growable: false);
  }

  OrderRecord createOrder({
    required List<CartItem> items,
    required ShippingAddress address,
    required ShippingOption shippingOption,
    required PaymentMethodOption paymentMethod,
    required int totalAmount,
  }) {
    final now = DateTime.now();
    final seq = (orders.length + 1).toString().padLeft(2, '0');
    final newOrder = OrderRecord(
      id: '#HKD-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}$seq',
      dateLabel: _formatIndonesianDate(now),
      status: paymentMethod.id == 'cod'
          ? OrderStatus.dikemas
          : OrderStatus.belumBayar,
      items: items
          .map(
            (cartItem) => OrderItemSummary(
              product: cartItem.product,
              variant: cartItem.variant,
              quantity: cartItem.quantity,
              unitPrice: cartItem.product.price,
            ),
          )
          .toList(growable: false),
      totalAmount: totalAmount,
      shippingMethodName: shippingOption.name,
      paymentMethodLabel: paymentMethod.label,
      trackingCode: 'HKD${now.millisecondsSinceEpoch.toString().substring(6)}',
      shippingAddressLabel:
          '${address.recipientSummary} — ${address.fullAddress}',
    );

    ordersListenable.value = List.unmodifiable([newOrder, ...orders]);
    return newOrder;
  }

  void payOrder(String orderId) {
    _updateOrder(
      orderId,
      (order) => order.copyWith(status: OrderStatus.dikemas),
    );
  }

  void markOrderDelivered(String orderId) {
    _updateOrder(
      orderId,
      (order) => order.copyWith(status: OrderStatus.selesai),
    );
  }

  void markOrderReviewed(String orderId) {
    _updateOrder(
      orderId,
      (order) => order.copyWith(hasReviewed: true),
    );
  }

  void _updateOrder(
    String orderId,
    OrderRecord Function(OrderRecord order) transform,
  ) {
    ordersListenable.value = List.unmodifiable(
      orders.map((o) => o.id == orderId ? transform(o) : o),
    );
  }

  static List<OrderRecord> _seedDefaultOrders(CatalogRepository catalog) {
    final products = catalog.getAllProducts();
    if (products.isEmpty) return const <OrderRecord>[];
    final royalCanin = products.firstWhere(
      (p) => p.id == 'prod-1',
      orElse: () => products.first,
    );
    final whiskas = products.firstWhere(
      (p) => p.id == 'prod-2',
      orElse: () => products.first,
    );
    final shampo = products.firstWhere(
      (p) => p.id == 'prod-4',
      orElse: () => products.first,
    );

    return [
      OrderRecord(
        id: '#HKD-20261207',
        dateLabel: '7 Des 2026',
        status: OrderStatus.belumBayar,
        items: [
          OrderItemSummary(
            product: royalCanin,
            variant: '2kg',
            quantity: 1,
            unitPrice: royalCanin.price,
          ),
          OrderItemSummary(
            product: shampo,
            variant: '250ml',
            quantity: 1,
            unitPrice: shampo.price,
          ),
        ],
        totalAmount: royalCanin.price + shampo.price,
        shippingMethodName: 'Reguler (1–2 hari)',
        paymentMethodLabel: 'QRIS',
        trackingCode: 'HKD98210471',
        shippingAddressLabel:
            'Siti Rahma • 0812-3456-7890 — Jl. Mawar No. 14, Kedaton, Bandar Lampung, 35141',
      ),
      OrderRecord(
        id: '#HKD-20261205',
        dateLabel: '5 Des 2026',
        status: OrderStatus.dikirim,
        items: [
          OrderItemSummary(
            product: whiskas,
            variant: '1.2kg',
            quantity: 2,
            unitPrice: whiskas.price,
          ),
        ],
        totalAmount: whiskas.price * 2,
        shippingMethodName: 'Reguler (1–2 hari)',
        paymentMethodLabel: 'Transfer Bank (VA)',
        trackingCode: 'HKD88412039',
        shippingAddressLabel:
            'Siti Rahma • 0812-3456-7890 — Jl. Mawar No. 14, Kedaton, Bandar Lampung, 35141',
      ),
      OrderRecord(
        id: '#HKD-20261201',
        dateLabel: '1 Des 2026',
        status: OrderStatus.selesai,
        items: [
          OrderItemSummary(
            product: shampo,
            variant: '250ml',
            quantity: 1,
            unitPrice: shampo.price,
          ),
        ],
        totalAmount: shampo.price,
        shippingMethodName: 'Hemat (3–4 hari)',
        paymentMethodLabel: 'QRIS',
        trackingCode: 'HKD77410028',
        shippingAddressLabel:
            'Siti Rahma • 0812-3456-7890 — Jl. Mawar No. 14, Kedaton, Bandar Lampung, 35141',
      ),
    ];
  }

  static String _formatIndonesianDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
