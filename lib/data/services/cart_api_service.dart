import '../models/cart_dto.dart';
import 'api_client.dart';

/// Layanan API untuk mengelola keranjang belanja (`/cart`).
class CartApiService {
  CartApiService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  void _validateQuantity(int quantity) {
    if (quantity < 1) {
      throw const ApiException('Jumlah produk minimal 1.');
    }
  }

  /// Mengambil keranjang belanja aktif pengguna.
  Future<CartDto> getCart() async {
    final json = await _apiClient.get('/cart', requiresAuth: true);
    return CartDto.fromJson(json);
  }

  /// Menambahkan produk ke keranjang belanja (jumlah minimal 1).
  Future<CartDto> addItem({
    required int productId,
    required int quantity,
  }) async {
    _validateQuantity(quantity);
    final json = await _apiClient.post(
      '/cart/items',
      body: {
        'product_id': productId,
        'quantity': quantity,
      },
      requiresAuth: true,
    );
    return CartDto.fromJson(json);
  }

  /// Memperbarui jumlah item keranjang tertentu (jumlah minimal 1).
  Future<CartDto> updateItemQuantity({
    required int itemId,
    required int quantity,
  }) async {
    _validateQuantity(quantity);
    final json = await _apiClient.put(
      '/cart/items/$itemId',
      body: {'quantity': quantity},
      requiresAuth: true,
    );
    return CartDto.fromJson(json);
  }

  /// Menghapus satu item dari keranjang belanja.
  Future<CartDto> removeItem(int itemId) async {
    final json = await _apiClient.delete(
      '/cart/items/$itemId',
      requiresAuth: true,
    );
    return CartDto.fromJson(json);
  }

  /// Mengosongkan seluruh item di keranjang belanja.
  Future<CartDto> clearCart() async {
    final json = await _apiClient.delete('/cart', requiresAuth: true);
    return CartDto.fromJson(json);
  }
}
