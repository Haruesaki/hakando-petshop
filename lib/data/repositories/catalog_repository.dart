import 'package:flutter/foundation.dart';

import '../../domain/models/catalog_models.dart';
import '../../domain/models/transaction_models.dart';
import '../models/api_parsing.dart';
import '../models/cart_dto.dart';
import '../models/category_dto.dart';
import '../models/product_dto.dart';
import '../services/api_client.dart';
import '../services/api_config.dart';
import '../services/cached_catalog_service.dart';
import '../services/cart_sync_service.dart';
import '../services/catalog_api_service.dart';
import '../services/token_storage_service.dart';

/// Sumber data katalog lokal & sinkronisasi Mola Store API untuk Beranda, Mall,
/// Detail Kategori, Pencarian, Detail Barang, Keranjang, dan Checkout.
class CatalogRepository {
  CatalogRepository({
    int initialCartCount = 2,
    List<CartItem>? initialCartItems,
    Set<String> initialFavoriteIds = const {},
    List<String>? initialRecentSearches,
    CachedCatalogService? cachedCatalogService,
    CartSyncService? cartSyncService,
    TokenStorageService? tokenStorage,
    bool? enableRemoteApi,
    String storeCategoryPrefix = 'hewan',
  })  : _cartItems = List<CartItem>.from(
          initialCartItems ?? _seedInitialCartItems(initialCartCount),
        ),
        _favoriteIds = Set<String>.from(initialFavoriteIds),
        _recentSearches = List<String>.from(
          initialRecentSearches ?? _defaultRecentSearches,
        ),
        _providedCachedCatalogService = cachedCatalogService,
        _providedCartSyncService = cartSyncService,
        _providedTokenStorage = tokenStorage,
        _isRemoteEnabled = enableRemoteApi ?? ApiConfig.isConfigured,
        _storeCategoryPrefix = storeCategoryPrefix.trim(),
        cartCountListenable = ValueNotifier<int>(initialCartCount) {
    final total = _computeCartCount(_cartItems);
    cartItemsListenable =
        ValueNotifier<List<CartItem>>(List.unmodifiable(_cartItems));
    if (initialCartItems != null || initialCartCount == 0 || initialCartCount == 2) {
      cartCountListenable.value = total;
    }
  }

  /// Instance bersama default untuk menyinkronkan jumlah keranjang & wishlist
  /// antar layar selama sesi frontend berjalan.
  static final CatalogRepository shared = CatalogRepository();

  static const List<String> _defaultRecentSearches = [
    'Royal Canin',
    'Pasir Kucing',
    'Shampo',
  ];

  static const List<String> popularSearchKeywords = [
    'Whiskas Tuna',
    'Vitamin Bulu',
    'Pasir Bentonite',
    'Mainan Kucing',
    'Snack Anjing',
  ];

  static const List<PromoVoucher> availableVouchers = [
    PromoVoucher(
      code: 'HEMAT15',
      title: 'Diskon Belanja Rp 15.000',
      description: 'Minimal belanja Rp 100.000 (Gratis ongkir Reguler)',
      discountAmount: 15000,
      minSpend: 100000,
    ),
    PromoVoucher(
      code: 'ANABUL25',
      title: 'Potongan Spesial Rp 25.000',
      description: 'Minimal belanja Rp 250.000 seluruh produk',
      discountAmount: 25000,
      minSpend: 250000,
    ),
  ];

  static const List<ShippingAddress> _addresses = [
    ShippingAddress(
      id: 'addr-1',
      recipientName: 'Siti Rahma',
      phone: '0812-3456-7890',
      fullAddress: 'Jl. Mawar No. 14, Kedaton, Bandar Lampung, 35141',
      isPrimary: true,
    ),
    ShippingAddress(
      id: 'addr-2',
      recipientName: 'Siti Rahma (Kantor)',
      phone: '0812-3456-7890',
      fullAddress: 'Jl. Z.A. Pagar Alam No. 88, Rajabasa, Bandar Lampung, 35144',
    ),
  ];

  static const List<ShippingOption> _shippingOptions = [
    ShippingOption(
      id: 'ship-reg',
      name: 'Reguler (1–2 hari)',
      etaLabel: 'Estimasi tiba besok – lusa',
      cost: 15000,
    ),
    ShippingOption(
      id: 'ship-exp',
      name: 'Ekspres (Same Day)',
      etaLabel: 'Tiba hari ini sebelum 20.00 WIB',
      cost: 28000,
    ),
    ShippingOption(
      id: 'ship-eco',
      name: 'Hemat (3–4 hari)',
      etaLabel: 'Ongkir ekonomis antar kota',
      cost: 9000,
    ),
  ];

  static const List<PaymentMethodOption> _paymentMethods = [
    PaymentMethodOption(
      id: 'qris',
      label: 'QRIS',
      subtitle: 'Bayar instan lewat dompet digital & m-banking',
    ),
    PaymentMethodOption(
      id: 'va',
      label: 'Transfer Bank (VA)',
      subtitle: 'BCA, Mandiri, BNI, BRI verifikasi otomatis',
    ),
    PaymentMethodOption(
      id: 'cod',
      label: 'Bayar di Tempat (COD)',
      subtitle: 'Bayar tunai ke kurir saat paket tiba',
    ),
  ];

  final CachedCatalogService? _providedCachedCatalogService;
  final CartSyncService? _providedCartSyncService;
  final TokenStorageService? _providedTokenStorage;
  final bool _isRemoteEnabled;
  final String _storeCategoryPrefix;

  late final CachedCatalogService _cachedCatalogService =
      _providedCachedCatalogService ?? CachedCatalogService();
  late final CartSyncService _cartSyncService =
      _providedCartSyncService ?? CartSyncService();
  late final TokenStorageService _tokenStorage =
      _providedTokenStorage ?? TokenStorageService();

  final List<CartItem> _cartItems;
  late final ValueNotifier<List<CartItem>> cartItemsListenable;
  final ValueNotifier<int> cartCountListenable;
  final ValueNotifier<int> catalogVersionListenable = ValueNotifier<int>(0);
  final Set<String> _favoriteIds;
  final List<String> _recentSearches;
  PromoVoucher? _appliedVoucher = availableVouchers.first;

  bool _hasHydratedRemoteCatalog = false;
  List<CategoryDto> _storeCategories = const [];
  int? _primaryStoreCategoryId;
  List<CategoryItem> _remoteCategories = const [];
  List<ProductItem> _remoteProducts = const [];
  PaginationDto? _remotePagination;
  bool _isHydratingCatalog = false;
  bool _isLoadingMoreProducts = false;
  String? _catalogError;
  String? _cartError;
  final Map<String, int> _remoteCartItemIds = <String, int>{};
  final Set<String> _unavailableCartItemKeys = <String>{};
  final Map<String, String> _preferredVariants = <String, String>{};

  int get cartCount => cartCountListenable.value;

  List<CartItem> get cartItems => List.unmodifiable(_cartItems);

  PromoVoucher? get appliedVoucher => _appliedVoucher;

  bool get isHydratingCatalog => _isHydratingCatalog;

  bool get isLoadingMoreProducts => _isLoadingMoreProducts;

  bool get hasMoreRemoteProducts =>
      _isRemoteEnabled && (_remotePagination?.hasNextPage ?? false);

  String? get catalogError => _catalogError;

  String? get cartError => _cartError;

  Set<String> get unavailableCartItemKeys =>
      Set.unmodifiable(_unavailableCartItemKeys);

  List<CartItem> get unavailableCartItems => _cartItems
      .where((item) => _unavailableCartItemKeys.contains(item.key))
      .toList(growable: false);

  bool get hasUnavailableCartItems => unavailableCartItems.isNotEmpty;

  List<ShippingAddress> getAddresses() => _addresses;

  List<ShippingOption> getShippingOptions() => _shippingOptions;

  List<PaymentMethodOption> getPaymentMethods() => _paymentMethods;

  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  bool isFavorite(String productId) => _favoriteIds.contains(productId);

  void toggleFavorite(String productId) {
    if (_favoriteIds.contains(productId)) {
      _favoriteIds.remove(productId);
    } else {
      _favoriteIds.add(productId);
    }
  }

  /// Menghidrasi kategori & produk halaman pertama dari Mola Store API.
  Future<void> hydrateFromApi({bool forceRefresh = false}) async {
    if (!_isRemoteEnabled) return;

    _isHydratingCatalog = true;
    _catalogError = null;

    try {
      final allCategories = await _cachedCatalogService.getAllCategories(
        forceRefresh: forceRefresh,
      );
      final matched = CatalogApiService.filterStoreCategories(
        allCategories,
        storePrefix: _storeCategoryPrefix,
      );

      _storeCategories = matched;
      _remoteCategories = matched.map(_mapCategoryDto).toList(growable: false);

      if (matched.isEmpty) {
        _primaryStoreCategoryId = null;
        _remoteProducts = const [];
        _remotePagination = null;
        _hasHydratedRemoteCatalog = true;
        _catalogError =
            'Kategori $_storeCategoryPrefix belum ditemukan di server.';
        catalogVersionListenable.value++;
        return;
      }

      if (matched.length == 1) {
        final primaryCategory = matched.first;
        _primaryStoreCategoryId = primaryCategory.id;
        final result = await _cachedCatalogService.getProductsByCategory(
          primaryCategory.id,
          page: 1,
          forceRefresh: forceRefresh,
        );
        _remoteProducts = result.items
            .map(_mapProductDto)
            .toList(growable: false);
        _remotePagination = result.pagination;
        _hasHydratedRemoteCatalog = true;
        catalogVersionListenable.value++;
        return;
      }

      _primaryStoreCategoryId = null;
      final categoryResults = await Future.wait(
        matched.map(
          (cat) => _cachedCatalogService.getProductsByCategory(
            cat.id,
            page: 1,
            forceRefresh: forceRefresh,
          ),
        ),
      );
      final seenIds = <int>{};
      final combinedProducts = <ProductItem>[];
      for (final result in categoryResults) {
        for (final dto in result.items) {
          if (seenIds.add(dto.id)) {
            combinedProducts.add(_mapProductDto(dto));
          }
        }
      }
      _remoteProducts = List<ProductItem>.unmodifiable(combinedProducts);
      _remotePagination = null;
      _hasHydratedRemoteCatalog = true;
      catalogVersionListenable.value++;
    } on ApiException catch (e) {
      _catalogError = e.message;
    } catch (e) {
      _catalogError = e.toString();
    } finally {
      _isHydratingCatalog = false;
    }
  }

  /// Memuat halaman produk berikutnya dari API apabila tersedia.
  Future<void> loadMoreProducts() async {
    final storeCategoryId = _primaryStoreCategoryId;
    if (!_isRemoteEnabled ||
        _isLoadingMoreProducts ||
        !hasMoreRemoteProducts ||
        storeCategoryId == null) {
      return;
    }

    final nextPage = (_remotePagination?.currentPage ?? 1) + 1;
    _isLoadingMoreProducts = true;
    _catalogError = null;

    try {
      final result = await _cachedCatalogService.getProductsByCategory(
        storeCategoryId,
        page: nextPage,
      );
      final existingIds = _remoteProducts.map((p) => p.id).toSet();
      final appended = result.items
          .map(_mapProductDto)
          .where((item) => existingIds.add(item.id))
          .toList(growable: false);

      _remoteProducts = [..._remoteProducts, ...appended];
      _remotePagination = result.pagination;
      catalogVersionListenable.value++;
    } on ApiException catch (e) {
      _catalogError = e.message;
    } catch (e) {
      _catalogError = e.toString();
    } finally {
      _isLoadingMoreProducts = false;
    }
  }

  /// Mencari produk ke endpoint `/products/search` saat remote API aktif.
  Future<List<ProductItem>> searchProductsRemote(String keyword) async {
    final trimmed = keyword.trim();
    if (!_isRemoteEnabled) {
      return filterProducts(query: keyword);
    }
    if (trimmed.isEmpty) {
      return filterProducts(query: '');
    }

    _catalogError = null;
    try {
      if (!_hasHydratedRemoteCatalog) {
        await hydrateFromApi();
      }
      if (_storeCategories.isEmpty) {
        return const [];
      }

      if (_primaryStoreCategoryId != null) {
        final result = await _cachedCatalogService.searchProducts(
          keyword: trimmed,
          categoryId: _primaryStoreCategoryId,
        );
        return result.items.map(_mapProductDto).toList(growable: false);
      }

      final allowedCategoryIds =
          _storeCategories.map((c) => c.id.toString()).toSet();
      final result = await _cachedCatalogService.searchProducts(
        keyword: trimmed,
      );
      return result.items
          .map(_mapProductDto)
          .where((item) => allowedCategoryIds.contains(item.categoryId))
          .toList(growable: false);
    } on ApiException catch (e) {
      _catalogError = e.message;
      return filterProducts(query: trimmed);
    } catch (e) {
      _catalogError = e.toString();
      return filterProducts(query: trimmed);
    }
  }

  /// Menyinkronkan keranjang belanja pengguna terautentikasi dari server.
  Future<void> syncCartFromApi() async {
    if (!_isRemoteEnabled) return;
    if (!await _hasAuthToken()) return;

    final syncedCart = await _cartSyncService.syncCart();
    if (syncedCart != null) {
      _cartError = null;
      _applySyncedCart(syncedCart);
    } else {
      _cartError = _cartSyncService.lastError;
    }
  }

  void addToCart({
    required ProductItem product,
    required String variant,
    int quantity = 1,
  }) {
    final targetKey = '${product.id}::$variant';
    final index = _cartItems.indexWhere((item) => item.key == targetKey);
    if (index >= 0) {
      final existing = _cartItems[index];
      _cartItems[index] = existing.copyWith(
        quantity: (existing.quantity + quantity).clamp(1, 99),
        isSelected: true,
      );
    } else {
      _cartItems.insert(
        0,
        CartItem(
          product: product,
          variant: variant,
          quantity: quantity.clamp(1, 99),
          isSelected: true,
        ),
      );
    }
    _syncCartListeners();
  }

  /// Menambahkan produk ke keranjang secara async (via API jika aktif & login).
  Future<void> addToCartAsync({
    required ProductItem product,
    required String variant,
    int quantity = 1,
  }) async {
    final remoteProductId = int.tryParse(product.id);
    if (_isRemoteEnabled &&
        remoteProductId != null &&
        await _hasAuthToken()) {
      _preferredVariants[product.id] = variant;
      final syncedCart = await _cartSyncService.addItem(
        productId: remoteProductId,
        quantity: quantity.clamp(1, 99),
      );
      if (syncedCart != null) {
        _cartError = null;
        _applySyncedCart(syncedCart);
      } else {
        _cartError = _cartSyncService.lastError;
      }
      return;
    }

    addToCart(product: product, variant: variant, quantity: quantity);
  }

  void toggleCartItemSelected(String itemKey) {
    final index = _cartItems.indexWhere((item) => item.key == itemKey);
    if (index < 0) return;
    _cartItems[index] = _cartItems[index].copyWith(
      isSelected: !_cartItems[index].isSelected,
    );
    _syncCartListeners();
  }

  void toggleSelectAllCartItems(bool selected) {
    for (int i = 0; i < _cartItems.length; i++) {
      _cartItems[i] = _cartItems[i].copyWith(isSelected: selected);
    }
    _syncCartListeners();
  }

  void updateCartItemQuantity(String itemKey, int newQuantity) {
    final index = _cartItems.indexWhere((item) => item.key == itemKey);
    if (index < 0) return;
    if (newQuantity <= 0) {
      _cartItems.removeAt(index);
      _remoteCartItemIds.remove(itemKey);
      _unavailableCartItemKeys.remove(itemKey);
    } else {
      _cartItems[index] = _cartItems[index].copyWith(
        quantity: newQuantity.clamp(1, 99),
      );
    }
    _syncCartListeners();
  }

  /// Memperbarui jumlah item keranjang secara async (via API jika aktif & login).
  Future<void> updateCartItemQuantityAsync(
    String itemKey,
    int newQuantity,
  ) async {
    final remoteItemId = _remoteCartItemIds[itemKey];
    if (_isRemoteEnabled &&
        remoteItemId != null &&
        await _hasAuthToken()) {
      final syncedCart = newQuantity <= 0
          ? await _cartSyncService.removeItem(remoteItemId)
          : await _cartSyncService.updateItemQuantity(
              itemId: remoteItemId,
              quantity: newQuantity.clamp(1, 99),
            );
      if (syncedCart != null) {
        _cartError = null;
        _applySyncedCart(syncedCart);
      } else {
        _cartError = _cartSyncService.lastError;
      }
      return;
    }

    updateCartItemQuantity(itemKey, newQuantity);
  }

  void removeCartItem(String itemKey) {
    _cartItems.removeWhere((item) => item.key == itemKey);
    _remoteCartItemIds.remove(itemKey);
    _unavailableCartItemKeys.remove(itemKey);
    _syncCartListeners();
  }

  /// Menghapus satu item keranjang secara async (via API jika aktif & login).
  Future<void> removeCartItemAsync(String itemKey) async {
    final remoteItemId = _remoteCartItemIds[itemKey];
    if (_isRemoteEnabled &&
        remoteItemId != null &&
        await _hasAuthToken()) {
      final syncedCart = await _cartSyncService.removeItem(remoteItemId);
      if (syncedCart != null) {
        _cartError = null;
        _applySyncedCart(syncedCart);
      } else {
        _cartError = _cartSyncService.lastError;
      }
      return;
    }

    removeCartItem(itemKey);
  }

  void removeSelectedCartItems() {
    final removedKeys = _cartItems
        .where((item) => item.isSelected)
        .map((item) => item.key)
        .toSet();
    _cartItems.removeWhere((item) => item.isSelected);
    _remoteCartItemIds.removeWhere((key, _) => removedKeys.contains(key));
    _unavailableCartItemKeys.removeAll(removedKeys);
    _syncCartListeners();
  }

  /// Menghapus seluruh item tercentang secara async (via API jika aktif & login).
  Future<void> removeSelectedCartItemsAsync() async {
    if (_isRemoteEnabled && await _hasAuthToken()) {
      final selectedItems = _cartItems
          .where((item) => item.isSelected)
          .toList(growable: false);
      if (selectedItems.isEmpty) return;

      CartDto? latestCart;
      bool hadRemoteFailure = false;
      final localKeysToRemove = <String>{};

      for (final item in selectedItems) {
        final remoteItemId = _remoteCartItemIds[item.key];
        if (remoteItemId == null) {
          localKeysToRemove.add(item.key);
          continue;
        }
        final syncedCart = await _cartSyncService.removeItem(remoteItemId);
        if (syncedCart != null) {
          latestCart = syncedCart;
        } else {
          hadRemoteFailure = true;
          _cartError = _cartSyncService.lastError;
        }
      }

      if (latestCart != null) {
        if (!hadRemoteFailure) {
          _cartError = null;
        }
        _applySyncedCart(latestCart);
      }
      if (localKeysToRemove.isNotEmpty) {
        _cartItems.removeWhere((item) => localKeysToRemove.contains(item.key));
        _unavailableCartItemKeys.removeAll(localKeysToRemove);
        _syncCartListeners();
      }
      return;
    }

    removeSelectedCartItems();
  }

  void clearCart() {
    _cartItems.clear();
    _remoteCartItemIds.clear();
    _unavailableCartItemKeys.clear();
    _syncCartListeners();
  }

  /// Mengosongkan keranjang secara async (via API jika aktif & login).
  Future<void> clearCartAsync() async {
    if (_isRemoteEnabled && await _hasAuthToken()) {
      final syncedCart = await _cartSyncService.clearCart();
      if (syncedCart != null) {
        _cartError = null;
        _applySyncedCart(syncedCart);
      } else {
        _cartError = _cartSyncService.lastError;
      }
      return;
    }

    clearCart();
  }

  void selectVoucher(PromoVoucher? voucher) {
    _appliedVoucher = voucher;
    _syncCartListeners();
  }

  void _syncCartListeners() {
    cartItemsListenable.value = List.unmodifiable(_cartItems);
    cartCountListenable.value = _computeCartCount(_cartItems);
  }

  Future<bool> _hasAuthToken() async {
    try {
      final token = await _tokenStorage.getToken();
      return token != null && token.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _applySyncedCart(CartDto cartDto) {
    final prevSelectedByProductId = <String, bool>{
      for (final item in _cartItems) item.product.id: item.isSelected,
    };
    final prevVariantByProductId = <String, String>{
      for (final item in _cartItems) item.product.id: item.variant,
    };

    _cartItems.clear();
    _remoteCartItemIds.clear();
    _unavailableCartItemKeys.clear();

    for (final itemDto in cartDto.items) {
      final productIdStr = itemDto.product.id.toString();
      final matchedRemote = _remoteProducts
          .where((p) => p.id == productIdStr)
          .firstOrNull;
      final variant = _preferredVariants[productIdStr] ??
          prevVariantByProductId[productIdStr] ??
          (matchedRemote != null && matchedRemote.variants.isNotEmpty
              ? matchedRemote.variants.first
              : 'Standar');
      final isUnavailable = !itemDto.product.isActive || itemDto.quantity <= 0;
      final product = _mapCartProduct(itemDto, matchedRemote, variant);
      final isSelected = isUnavailable
          ? false
          : (prevSelectedByProductId[productIdStr] ?? true);

      final cartItem = CartItem(
        product: product,
        variant: variant,
        quantity: itemDto.quantity,
        isSelected: isSelected,
      );

      _cartItems.add(cartItem);
      _remoteCartItemIds[cartItem.key] = itemDto.id;
      if (isUnavailable) {
        _unavailableCartItemKeys.add(cartItem.key);
      }
    }

    _syncCartListeners();
  }

  ProductItem _mapCartProduct(
    CartItemDto itemDto,
    ProductItem? matchedRemote,
    String fallbackVariant,
  ) {
    final resolvedName = itemDto.product.name.trim().isNotEmpty
        ? itemDto.product.name.trim()
        : (matchedRemote?.name ?? 'Produk Hakando');
    final resolvedPrice =
        itemDto.priceInt > 0 ? itemDto.priceInt : (matchedRemote?.price ?? 0);
    final resolvedImage = itemDto.product.imageUrl ?? matchedRemote?.imageUrl;
    final resolvedStock = itemDto.product.isActive
        ? (matchedRemote?.stock ?? (itemDto.quantity > 0 ? itemDto.quantity : 1))
        : 0;

    return ProductItem(
      id: itemDto.product.id.toString(),
      name: resolvedName,
      categoryId: matchedRemote?.categoryId ?? '0',
      categoryLabel: matchedRemote?.categoryLabel ??
          (itemDto.product.sku.isNotEmpty ? itemDto.product.sku : 'Produk'),
      subCategory: matchedRemote?.subCategory ?? 'Umum',
      price: resolvedPrice,
      rating: matchedRemote?.rating ?? 4.8,
      reviewCount: matchedRemote?.reviewCount ?? 0,
      soldCount: matchedRemote?.soldCount ?? 0,
      stock: resolvedStock,
      description: matchedRemote?.description ?? resolvedName,
      variants: matchedRemote?.variants ?? [fallbackVariant],
      gallerySlideCount: matchedRemote?.gallerySlideCount ?? 1,
      isBestSeller: itemDto.product.isActive && resolvedStock > 0,
      reviews: matchedRemote?.reviews ?? const [],
      imageUrl: resolvedImage,
    );
  }

  CategoryItem _mapCategoryDto(CategoryDto dto) {
    final cleanName = dto.name.trim().isNotEmpty ? dto.name.trim() : 'Kategori';
    final cleanDesc = dto.description?.trim();
    return CategoryItem(
      id: dto.id.toString(),
      name: cleanName,
      headline: 'Kebutuhan $cleanName',
      subtitle: (cleanDesc != null && cleanDesc.isNotEmpty)
          ? cleanDesc
          : 'Produk pilihan untuk hewan kesayangan',
      iconAsset: _resolveCategoryIconAsset(dto.slug, cleanName),
      productCount: dto.productsCount ?? 0,
      subCategories: const ['Semua'],
      imageUrl: dto.imageUrl,
    );
  }

  ProductItem _mapProductDto(ProductDto dto) {
    final categoryName = dto.category?.name.trim();
    final categoryLabel =
        (categoryName != null && categoryName.isNotEmpty) ? categoryName : 'Umum';
    final cleanDesc = dto.description?.trim();

    return ProductItem(
      id: dto.id.toString(),
      name: dto.name.trim().isNotEmpty ? dto.name.trim() : dto.sku,
      categoryId: dto.category?.id.toString() ?? '0',
      categoryLabel: categoryLabel,
      subCategory: categoryLabel,
      price: dto.priceInt,
      rating: 4.8,
      reviewCount: 0,
      soldCount: 0,
      stock: dto.stock,
      description:
          (cleanDesc != null && cleanDesc.isNotEmpty) ? cleanDesc : dto.name,
      variants: const ['Standar'],
      gallerySlideCount: 1,
      isBestSeller: dto.isActive && dto.stock > 0,
      imageUrl: dto.imageUrl,
    );
  }

  static String _resolveCategoryIconAsset(String slug, String name) {
    final text = '$slug $name'.toLowerCase();
    if (text.contains('pasir') || text.contains('litter')) {
      return 'assets/icons/ic_cat_pasir.svg';
    }
    if (text.contains('vitamin') ||
        text.contains('suplemen') ||
        text.contains('supplement')) {
      return 'assets/icons/ic_cat_vitamin.svg';
    }
    if (text.contains('mainan') || text.contains('toy')) {
      return 'assets/icons/ic_cat_mainan.svg';
    }
    if (text.contains('perawatan') ||
        text.contains('grooming') ||
        text.contains('shampo') ||
        text.contains('mandi')) {
      return 'assets/icons/ic_cat_perawatan.svg';
    }
    if (text.contains('aksesoris') ||
        text.contains('aksesori') ||
        text.contains('accessor') ||
        text.contains('kalung') ||
        text.contains('harness')) {
      return 'assets/icons/ic_cat_aksesoris.svg';
    }
    if (text.contains('makanan') ||
        text.contains('food') ||
        text.contains('pakan') ||
        text.contains('snack') ||
        text.contains('treat')) {
      return 'assets/icons/ic_cat_makanan.svg';
    }
    if (text.contains('anjing') || text.contains('dog')) {
      return 'assets/icons/ic_cat_anjing.svg';
    }
    return 'assets/icons/ic_cat_kucing.svg';
  }

  static int _computeCartCount(List<CartItem> items) {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }

  static List<CartItem> _seedInitialCartItems(int initialCartCount) {
    if (initialCartCount <= 0) return const [];
    final royalCanin = _products.firstWhere((p) => p.id == 'prod-1');
    final shampo = _products.firstWhere((p) => p.id == 'prod-4');
    if (initialCartCount == 1) {
      return [CartItem(product: royalCanin, variant: '2kg', quantity: 1)];
    }
    return [
      CartItem(product: royalCanin, variant: '2kg', quantity: 1),
      CartItem(product: shampo, variant: '250ml', quantity: 1),
    ];
  }

  void addRecentSearch(String keyword) {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;
    _recentSearches.removeWhere(
      (item) => item.toLowerCase() == trimmed.toLowerCase(),
    );
    _recentSearches.insert(0, trimmed);
    if (_recentSearches.length > 8) {
      _recentSearches.removeLast();
    }
  }

  void removeRecentSearch(String keyword) {
    _recentSearches.remove(keyword);
  }

  void clearRecentSearches() {
    _recentSearches.clear();
  }

  List<PromoBannerItem> getPromoBanners() => _promoBanners;

  List<CategoryItem> getCategories() {
    if (_hasHydratedRemoteCatalog) {
      return List.unmodifiable(_remoteCategories);
    }
    return _categories;
  }

  CategoryItem getCategoryById(String id) {
    final source = getCategories();
    return source.firstWhere(
      (cat) => cat.id == id,
      orElse: () => source.isEmpty ? _categories.first : source.first,
    );
  }

  List<ProductItem> getAllProducts() {
    if (_hasHydratedRemoteCatalog) {
      return List.unmodifiable(_remoteProducts);
    }
    return _products;
  }

  List<ProductItem> getBestSellerProducts() {
    return getAllProducts()
        .where((p) => p.isBestSeller)
        .toList(growable: false);
  }

  List<ProductItem> filterProducts({
    String? categoryId,
    String? mallFilter,
    String? subCategory,
    String query = '',
    CatalogSortOption sortBy = CatalogSortOption.terpopuler,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final source = getAllProducts();
    final usingRemote =
        _hasHydratedRemoteCatalog || _remoteProducts.isNotEmpty;

    final filtered = source.where((product) {
      if (categoryId != null && categoryId != 'all') {
        if (!usingRemote && categoryId == 'kucing') {
          final isCat = product.categoryId == 'kucing' ||
              product.categoryLabel.toLowerCase().contains('kucing');
          if (!isCat) return false;
        } else if (!usingRemote && categoryId == 'anjing') {
          final isDog = product.categoryId == 'anjing' ||
              product.categoryLabel.toLowerCase().contains('anjing');
          if (!isDog) return false;
        } else if (product.categoryId != categoryId) {
          return false;
        }
      }

      if (mallFilter != null && mallFilter != 'Semua') {
        final label = product.categoryLabel.toLowerCase();
        final filterLower = mallFilter.toLowerCase();
        if (!label.contains(filterLower) &&
            product.categoryId.toLowerCase() != filterLower) {
          return false;
        }
      }

      if (subCategory != null && subCategory != 'Semua') {
        if (product.subCategory.toLowerCase() != subCategory.toLowerCase()) {
          return false;
        }
      }

      if (normalizedQuery.isNotEmpty) {
        final matchesName =
            product.name.toLowerCase().contains(normalizedQuery);
        final matchesCat =
            product.categoryLabel.toLowerCase().contains(normalizedQuery);
        final matchesSub =
            product.subCategory.toLowerCase().contains(normalizedQuery);
        if (!matchesName && !matchesCat && !matchesSub) {
          return false;
        }
      }

      return true;
    }).toList();

    switch (sortBy) {
      case CatalogSortOption.terpopuler:
      case CatalogSortOption.terlaris:
        filtered.sort((a, b) => b.soldCount.compareTo(a.soldCount));
      case CatalogSortOption.termurah:
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case CatalogSortOption.termahal:
        filtered.sort((a, b) => b.price.compareTo(a.price));
      case CatalogSortOption.ratingTertinggi:
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
    }

    return filtered;
  }

  static const List<PromoBannerItem> _promoBanners = [
    PromoBannerItem(
      id: 'promo-1',
      badgeText: 'Promo Minggu Ini',
      title: 'Diskon 20% Makanan Kucing',
      subtitle: 'Gratis ongkir min. belanja Rp 100rb',
      ctaLabel: 'Belanja Sekarang',
      targetCategoryId: 'kucing',
    ),
    PromoBannerItem(
      id: 'promo-2',
      badgeText: 'Spesial Perawatan',
      title: 'Paket Grooming Hemat 15%',
      subtitle: 'Shampo anti jamur & sisir lembut',
      ctaLabel: 'Lihat Paket',
      targetCategoryId: 'perawatan',
    ),
    PromoBannerItem(
      id: 'promo-3',
      badgeText: 'Stok Baru',
      title: 'Vitamin Bulu & Imunitas',
      subtitle: 'Omega-3 pilihan untuk kucing & anjing',
      ctaLabel: 'Cek Vitamin',
      targetCategoryId: 'vitamin',
    ),
  ];

  static const List<CategoryItem> _categories = [
    CategoryItem(
      id: 'kucing',
      name: 'Kucing',
      headline: 'Kebutuhan Kucing',
      subtitle: 'Makanan, pasir, & perawatan',
      iconAsset: 'assets/icons/ic_cat_kucing.svg',
      productCount: 32,
      subCategories: ['Semua', 'Dry Food', 'Wet Food', 'Pasir', 'Vitamin'],
    ),
    CategoryItem(
      id: 'anjing',
      name: 'Anjing',
      headline: 'Kebutuhan Anjing',
      subtitle: 'Nutrisi, snack, & kalung jalan',
      iconAsset: 'assets/icons/ic_cat_anjing.svg',
      productCount: 18,
      subCategories: ['Semua', 'Dry Food', 'Snack', 'Aksesoris'],
    ),
    CategoryItem(
      id: 'makanan',
      name: 'Makanan',
      headline: 'Makanan Harian',
      subtitle: 'Kibble bernutrisi & makanan basah',
      iconAsset: 'assets/icons/ic_cat_makanan.svg',
      productCount: 24,
      subCategories: ['Semua', 'Dry Food', 'Wet Food', 'Snack'],
    ),
    CategoryItem(
      id: 'perawatan',
      name: 'Perawatan',
      headline: 'Grooming & Perawatan',
      subtitle: 'Shampo lembut, sisir, & pembersih',
      iconAsset: 'assets/icons/ic_cat_perawatan.svg',
      productCount: 14,
      subCategories: ['Semua', 'Shampo', 'Sisir', 'Kebersihan'],
    ),
    CategoryItem(
      id: 'vitamin',
      name: 'Vitamin',
      headline: 'Vitamin & Suplemen',
      subtitle: 'Jaga imun, nafsu makan, & kilau bulu',
      iconAsset: 'assets/icons/ic_cat_vitamin.svg',
      productCount: 12,
      subCategories: ['Semua', 'Bulu', 'Imunitas', 'Pencernaan'],
    ),
    CategoryItem(
      id: 'mainan',
      name: 'Mainan',
      headline: 'Mainan Interaktif',
      subtitle: 'Tongkat bulu, bola, & pengasah cakar',
      iconAsset: 'assets/icons/ic_cat_mainan.svg',
      productCount: 16,
      subCategories: ['Semua', 'Interaktif', 'Bola', 'Garukan'],
    ),
    CategoryItem(
      id: 'pasir',
      name: 'Pasir',
      headline: 'Pasir & Litter Box',
      subtitle: 'Tofu soya, bentonite wangi, & serok',
      iconAsset: 'assets/icons/ic_cat_pasir.svg',
      productCount: 10,
      subCategories: ['Semua', 'Pasir Tofu', 'Bentonite', 'Litter Box'],
    ),
    CategoryItem(
      id: 'aksesoris',
      name: 'Aksesoris',
      headline: 'Aksesoris Hewan',
      subtitle: 'Kalung lonceng, harness, & tempat makan',
      iconAsset: 'assets/icons/ic_cat_aksesoris.svg',
      productCount: 15,
      subCategories: ['Semua', 'Kalung', 'Tempat Makan', 'Tas'],
    ),
  ];

  static const List<ProductItem> _products = [
    ProductItem(
      id: 'prod-1',
      name: 'Royal Canin Persian Adult 2kg',
      categoryId: 'kucing',
      categoryLabel: 'Makanan Kucing',
      subCategory: 'Dry Food',
      price: 245000,
      rating: 4.9,
      reviewCount: 48,
      soldCount: 120,
      stock: 18,
      description:
          'Nutrisi lengkap khusus kucing Persia dewasa untuk menjaga kesehatan bulu panjang, kulit lembut, dan pencernaan nyaman.',
      variants: ['400g', '2kg', '4kg'],
      isBestSeller: true,
      reviews: [
        ProductReview(
          author: 'Sari P.',
          rating: 5.0,
          comment: 'Kucingku lahap banget!',
        ),
        ProductReview(
          author: 'Dimas R.',
          rating: 4.9,
          comment: 'Bulu Mochi jadi makin halus dan tidak rontok.',
        ),
      ],
    ),
    ProductItem(
      id: 'prod-2',
      name: 'Whiskas Tuna Dewasa 1.2kg',
      categoryId: 'kucing',
      categoryLabel: 'Makanan Kucing',
      subCategory: 'Dry Food',
      price: 72000,
      rating: 4.9,
      reviewCount: 74,
      soldCount: 210,
      stock: 35,
      description:
          'Kibble renyah rasa ikan tuna laut dengan kandungan omega 3 & 6 seimbang untuk energi harian kucing dewasa.',
      variants: ['480g', '1.2kg', '3kg'],
      isBestSeller: false,
      reviews: [
        ProductReview(
          author: 'Rina W.',
          rating: 4.9,
          comment: 'Harga hemat dan pengiriman cepat.',
        ),
      ],
    ),
    ProductItem(
      id: 'prod-3',
      name: 'Pro Plan Kitten Salmon 1.5kg',
      categoryId: 'kucing',
      categoryLabel: 'Makanan Kucing',
      subCategory: 'Dry Food',
      price: 185000,
      rating: 4.8,
      reviewCount: 31,
      soldCount: 95,
      stock: 22,
      description:
          'Formula kolostrum dan DHA tinggi untuk mendukung perkembangan otak, penglihatan, dan daya tahan anak kucing.',
      variants: ['400g', '1.5kg'],
      isBestSeller: false,
      reviews: [
        ProductReview(
          author: 'Bima A.',
          rating: 4.8,
          comment: 'Cocok untuk kitten umur 3 bulan.',
        ),
      ],
    ),
    ProductItem(
      id: 'prod-4',
      name: 'Shampo Kucing Anti Jamur 250ml',
      categoryId: 'perawatan',
      categoryLabel: 'Perawatan',
      subCategory: 'Shampo',
      price: 68000,
      rating: 4.8,
      reviewCount: 29,
      soldCount: 85,
      stock: 27,
      description:
          'Shampo lembut bebas paraben dengan ekstrak oat dan tea tree untuk membantu meredakan jamur serta menjaga kelembutan bulu.',
      variants: ['250ml', '500ml'],
      isBestSeller: true,
      reviews: [
        ProductReview(
          author: 'Nadia K.',
          rating: 4.9,
          comment: 'Wanginya lembut dan aman di kulit sensitif.',
        ),
      ],
    ),
    ProductItem(
      id: 'prod-5',
      name: 'Pedigree Beef & Veg 1.5kg',
      categoryId: 'anjing',
      categoryLabel: 'Makanan Anjing',
      subCategory: 'Dry Food',
      price: 89000,
      rating: 4.7,
      reviewCount: 22,
      soldCount: 64,
      stock: 19,
      description:
          'Nutrisi harian anjing dewasa dengan daging sapi pilihan, sayuran sehat, serta kalsium untuk tulang dan gigi kuat.',
      variants: ['1.5kg', '3kg'],
      isBestSeller: false,
      reviews: [
        ProductReview(
          author: 'Tono S.',
          rating: 4.7,
          comment: 'Pudelku suka sekali dengan rasa beef ini.',
        ),
      ],
    ),
    ProductItem(
      id: 'prod-6',
      name: 'Pasir Tofu Soya Kopi 7L',
      categoryId: 'pasir',
      categoryLabel: 'Pasir Kucing',
      subCategory: 'Pasir',
      price: 58000,
      rating: 4.8,
      reviewCount: 53,
      soldCount: 175,
      stock: 42,
      description:
          'Pasir tahu organik bebas debu dengan daya gumpal cepat dan aroma kopi lembut yang efektif mengunci bau tidak sedap.',
      variants: ['7L (Kopi)', '7L (Lavender)'],
      isBestSeller: false,
      reviews: [
        ProductReview(
          author: 'Laras M.',
          rating: 4.9,
          comment: 'Tidak berdebu dan mudah dibersihkan.',
        ),
      ],
    ),
    ProductItem(
      id: 'prod-7',
      name: 'Tongkat Bulu Interaktif',
      categoryId: 'mainan',
      categoryLabel: 'Mainan',
      subCategory: 'Interaktif',
      price: 35000,
      rating: 4.9,
      reviewCount: 41,
      soldCount: 140,
      stock: 30,
      description:
          'Tongkat pemancing ringan dengan bulu alami dan lonceng kecil untuk melatih refleks serta menjaga kebugaran kucing.',
      variants: ['Merah Hangat', 'Biru Laut'],
      isBestSeller: false,
      reviews: [
        ProductReview(
          author: 'Fajar N.',
          rating: 5.0,
          comment: 'Kucing jadi aktif bermain setiap sore.',
        ),
      ],
    ),
    ProductItem(
      id: 'prod-8',
      name: 'Minyak Ikan Omega-3 60 Kapsul',
      categoryId: 'vitamin',
      categoryLabel: 'Vitamin',
      subCategory: 'Vitamin',
      price: 62000,
      rating: 4.8,
      reviewCount: 36,
      soldCount: 112,
      stock: 25,
      description:
          'Suplemen minyak ikan murni kaya EPA & DHA untuk mendukung kesehatan jantung, persendian, dan mengurangi kerontokan bulu.',
      variants: ['30 Kapsul', '60 Kapsul'],
      isBestSeller: false,
      reviews: [
        ProductReview(
          author: 'Putri H.',
          rating: 4.8,
          comment: 'Tinggal campur ke makanan basah, langsung habis.',
        ),
      ],
    ),
    ProductItem(
      id: 'prod-9',
      name: 'Me-O Creamy Treats Salmon 4x15g',
      categoryId: 'makanan',
      categoryLabel: 'Makanan Kucing',
      subCategory: 'Wet Food',
      price: 24000,
      rating: 4.9,
      reviewCount: 62,
      soldCount: 230,
      stock: 50,
      description:
          'Camilan lembut kaya taurin dan vitamin E rasa salmon segar sebagai hadiah manis atau campuran nafsu makan.',
      variants: ['Salmon', 'Tuna', 'Ayam'],
      isBestSeller: false,
      reviews: [
        ProductReview(
          author: 'Dewi L.',
          rating: 5.0,
          comment: 'Andalan kalau kucing lagi susah makan.',
        ),
      ],
    ),
    ProductItem(
      id: 'prod-10',
      name: 'Kalung Lonceng Kulit Lembut',
      categoryId: 'aksesoris',
      categoryLabel: 'Aksesoris',
      subCategory: 'Kalung',
      price: 42000,
      rating: 4.7,
      reviewCount: 19,
      soldCount: 58,
      stock: 16,
      description:
          'Kalung pengaman leher hewan dengan bahan kulit sintetis empuk, gesper pelepas aman, dan lonceng mungil.',
      variants: ['S (Kucing)', 'M (Anjing Kecil)'],
      isBestSeller: false,
      reviews: [
        ProductReview(
          author: 'Yoga P.',
          rating: 4.7,
          comment: 'Jahitan rapi dan tidak bikin iritasi.',
        ),
      ],
    ),
  ];
}
