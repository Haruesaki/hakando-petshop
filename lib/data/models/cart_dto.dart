import '../services/api_config.dart';
import 'api_parsing.dart';

/// DTO ringkasan produk pada item keranjang belanja.
class CartProductSummaryDto {
  const CartProductSummaryDto({
    required this.id,
    required this.name,
    required this.sku,
    this.imageUrl,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String sku;
  final String? imageUrl;
  final bool isActive;

  factory CartProductSummaryDto.fromJson(Map<String, dynamic> json) {
    final rawImage = pickNonEmptyString([
      json['image_url'],
      json['imageUrl'],
      json['image'],
      json['thumbnail_url'],
      json['thumbnail'],
    ]);

    return CartProductSummaryDto(
      id: parseApiInt(json['id']) ?? 0,
      name: pickNonEmptyString([json['name']]) ?? '',
      sku: pickNonEmptyString([json['sku']]) ?? '',
      imageUrl: ApiConfig.resolveStorageUrl(rawImage),
      isActive: parseApiBool(json['is_active'] ?? json['isActive']) ?? true,
    );
  }
}

/// DTO satu baris item di dalam keranjang belanja.
class CartItemDto {
  const CartItemDto({
    required this.id,
    required this.product,
    required this.quantity,
    required this.price,
    required this.subtotal,
  });

  final int id;
  final CartProductSummaryDto product;
  final int quantity;
  final double price;
  final double subtotal;

  /// Harga satuan yang dibulatkan ke bilangan bulat terdekat.
  int get priceInt => price.round();

  /// Subtotal item yang dibulatkan ke bilangan bulat terdekat.
  int get subtotalInt => subtotal.round();

  factory CartItemDto.fromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    final productMap = rawProduct is Map
        ? (rawProduct is Map<String, dynamic>
            ? rawProduct
            : Map<String, dynamic>.from(rawProduct))
        : <String, dynamic>{
            'id': json['product_id'],
            'name': json['product_name'],
            'sku': json['product_sku'],
            'image_url':
                json['product_image'] ?? json['image_url'] ?? json['image'],
          };

    return CartItemDto(
      id: parseApiInt(json['id']) ?? 0,
      product: CartProductSummaryDto.fromJson(productMap),
      quantity: parseApiInt(json['quantity'] ?? json['qty']) ?? 0,
      price: parseApiDouble(json['price'] ?? json['unit_price']) ?? 0.0,
      subtotal: parseApiDouble(json['subtotal']) ?? 0.0,
    );
  }
}

/// DTO keranjang belanja aktif dari endpoint `/cart`.
class CartDto {
  const CartDto({
    required this.id,
    required this.status,
    required this.totalItems,
    required this.totalPrice,
    required this.items,
  });

  final int id;
  final String status;
  final int totalItems;
  final double totalPrice;
  final List<CartItemDto> items;

  /// Total harga keranjang yang dibulatkan ke bilangan bulat terdekat.
  int get totalPriceInt => totalPrice.round();

  factory CartDto.fromJson(Map<String, dynamic> json) {
    final root = unwrapDataMap(json);
    final rawCart = root['cart'];
    final cartMap = rawCart is Map
        ? (rawCart is Map<String, dynamic>
            ? rawCart
            : Map<String, dynamic>.from(rawCart))
        : root;

    final rawItems = cartMap['items'];
    final items = rawItems is List
        ? <CartItemDto>[
            for (final item in rawItems)
              if (item is Map)
                CartItemDto.fromJson(
                  item is Map<String, dynamic>
                      ? item
                      : Map<String, dynamic>.from(item),
                ),
          ]
        : const <CartItemDto>[];

    return CartDto(
      id: parseApiInt(cartMap['id']) ?? 0,
      status: pickNonEmptyString([cartMap['status']]) ?? '',
      totalItems:
          parseApiInt(cartMap['total_items'] ?? cartMap['totalItems']) ?? 0,
      totalPrice:
          parseApiDouble(cartMap['total_price'] ?? cartMap['totalPrice']) ??
              0.0,
      items: items,
    );
  }
}
