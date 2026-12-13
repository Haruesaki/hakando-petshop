import 'package:flutter/foundation.dart';

import '../../domain/models/catalog_models.dart';
import '../../domain/models/transaction_models.dart';

/// Sumber data katalog lokal & state sesi frontend untuk Beranda, Mall,
/// Detail Kategori, Pencarian, Detail Barang, Keranjang, dan Checkout.
class CatalogRepository {
  CatalogRepository({
    int initialCartCount = 2,
    List<CartItem>? initialCartItems,
    Set<String> initialFavoriteIds = const {},
    List<String>? initialRecentSearches,
  })  : _cartItems = List<CartItem>.from(
          initialCartItems ?? _seedInitialCartItems(initialCartCount),
        ),
        _favoriteIds = Set<String>.from(initialFavoriteIds),
        _recentSearches = List<String>.from(
          initialRecentSearches ?? _defaultRecentSearches,
        ),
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

  final List<CartItem> _cartItems;
  late final ValueNotifier<List<CartItem>> cartItemsListenable;
  final ValueNotifier<int> cartCountListenable;
  final Set<String> _favoriteIds;
  final List<String> _recentSearches;
  PromoVoucher? _appliedVoucher = availableVouchers.first;

  int get cartCount => cartCountListenable.value;

  List<CartItem> get cartItems => List.unmodifiable(_cartItems);

  PromoVoucher? get appliedVoucher => _appliedVoucher;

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
    } else {
      _cartItems[index] = _cartItems[index].copyWith(
        quantity: newQuantity.clamp(1, 99),
      );
    }
    _syncCartListeners();
  }

  void removeCartItem(String itemKey) {
    _cartItems.removeWhere((item) => item.key == itemKey);
    _syncCartListeners();
  }

  void removeSelectedCartItems() {
    _cartItems.removeWhere((item) => item.isSelected);
    _syncCartListeners();
  }

  void selectVoucher(PromoVoucher? voucher) {
    _appliedVoucher = voucher;
    _syncCartListeners();
  }

  void _syncCartListeners() {
    cartItemsListenable.value = List.unmodifiable(_cartItems);
    cartCountListenable.value = _computeCartCount(_cartItems);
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

  List<CategoryItem> getCategories() => _categories;

  CategoryItem getCategoryById(String id) {
    return _categories.firstWhere(
      (cat) => cat.id == id,
      orElse: () => _categories.first,
    );
  }

  List<ProductItem> getAllProducts() => _products;

  List<ProductItem> getBestSellerProducts() {
    return _products.where((p) => p.isBestSeller).toList(growable: false);
  }

  List<ProductItem> filterProducts({
    String? categoryId,
    String? mallFilter,
    String? subCategory,
    String query = '',
    CatalogSortOption sortBy = CatalogSortOption.terpopuler,
  }) {
    final normalizedQuery = query.trim().toLowerCase();

    final filtered = _products.where((product) {
      if (categoryId != null && categoryId != 'all') {
        if (categoryId == 'kucing') {
          final isCat = product.categoryId == 'kucing' ||
              product.categoryLabel.toLowerCase().contains('kucing');
          if (!isCat) return false;
        } else if (categoryId == 'anjing') {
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
