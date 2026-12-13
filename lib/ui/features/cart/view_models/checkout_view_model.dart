import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/catalog_repository.dart';
import '../../../../data/repositories/order_repository.dart';
import '../../../../domain/models/catalog_models.dart';
import '../../../../domain/models/transaction_models.dart';

/// ViewModel untuk layar 12 - Checkout.
class CheckoutViewModel extends ChangeNotifier {
  CheckoutViewModel({
    CatalogRepository? catalogRepository,
    OrderRepository? orderRepository,
    this.directItems,
  })  : _catalogRepository = catalogRepository ?? CatalogRepository.shared,
        _orderRepository = orderRepository ?? OrderRepository.shared,
        _selectedAddress =
            (catalogRepository ?? CatalogRepository.shared).getAddresses().first,
        _selectedShipping = (catalogRepository ?? CatalogRepository.shared)
            .getShippingOptions()
            .first,
        _selectedPayment = (catalogRepository ?? CatalogRepository.shared)
            .getPaymentMethods()
            .first;

  final CatalogRepository _catalogRepository;
  final OrderRepository _orderRepository;
  final List<CartItem>? directItems;

  ShippingAddress _selectedAddress;
  ShippingOption _selectedShipping;
  PaymentMethodOption _selectedPayment;
  bool _isSubmitting = false;

  bool get isDirectBuy => directItems != null;

  List<CartItem> get items {
    if (directItems != null) return List.unmodifiable(directItems!);
    return _catalogRepository.cartItems
        .where((item) => item.isSelected)
        .toList(growable: false);
  }

  int get totalQuantity =>
      items.fold(0, (sum, item) => sum + item.quantity);

  List<ShippingAddress> get addresses => _catalogRepository.getAddresses();

  List<ShippingOption> get shippingOptions =>
      _catalogRepository.getShippingOptions();

  List<PaymentMethodOption> get paymentMethods =>
      _catalogRepository.getPaymentMethods();

  ShippingAddress get selectedAddress => _selectedAddress;

  ShippingOption get selectedShipping => _selectedShipping;

  PaymentMethodOption get selectedPayment => _selectedPayment;

  PromoVoucher? get appliedVoucher => _catalogRepository.appliedVoucher;

  bool get isSubmitting => _isSubmitting;

  int get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  int get shippingCost => items.isEmpty ? 0 : _selectedShipping.cost;

  int get discountAmount {
    final voucher = appliedVoucher;
    if (voucher == null || items.isEmpty) return 0;
    if (subtotal < voucher.minSpend) return 0;
    return math.min(voucher.discountAmount, subtotal + shippingCost);
  }

  int get totalPayment =>
      math.max(0, subtotal + shippingCost - discountAmount);

  String get formattedSubtotal => formatRupiah(subtotal);

  String get formattedShippingCost => formatRupiah(shippingCost);

  String get formattedDiscount => '−${formatRupiah(discountAmount)}';

  String get formattedTotalPayment => formatRupiah(totalPayment);

  void selectAddress(ShippingAddress address) {
    _selectedAddress = address;
    notifyListeners();
  }

  void selectShipping(ShippingOption option) {
    _selectedShipping = option;
    notifyListeners();
  }

  void selectPayment(PaymentMethodOption method) {
    _selectedPayment = method;
    notifyListeners();
  }

  OrderRecord? placeOrder() {
    if (items.isEmpty || _isSubmitting) return null;
    _isSubmitting = true;
    notifyListeners();

    final createdOrder = _orderRepository.createOrder(
      items: items,
      address: _selectedAddress,
      shippingOption: _selectedShipping,
      paymentMethod: _selectedPayment,
      totalAmount: totalPayment,
    );

    if (!isDirectBuy) {
      _catalogRepository.removeSelectedCartItems();
    }

    _isSubmitting = false;
    notifyListeners();
    return createdOrder;
  }
}
