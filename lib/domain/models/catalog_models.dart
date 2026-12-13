/// Memformat nominal Rupiah Indonesia tanpa ketergantungan paket eksternal.
String formatRupiah(int amount) {
  final isNegative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write('.');
    }
  }
  return '${isNegative ? '-' : ''}Rp $buffer';
}

/// Opsi pengurutan daftar produk di Mall dan Detail Kategori.
enum CatalogSortOption {
  terpopuler('Terpopuler'),
  terlaris('Terlaris'),
  termurah('Termurah'),
  termahal('Termahal'),
  ratingTertinggi('Rating Tertinggi');

  const CatalogSortOption(this.label);
  final String label;
}

/// Data kategori produk Hakando.
class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.headline,
    required this.subtitle,
    required this.iconAsset,
    required this.productCount,
    this.subCategories = const ['Semua'],
    this.imageUrl,
  });

  final String id;
  final String name;
  final String headline;
  final String subtitle;
  final String iconAsset;
  final int productCount;
  final List<String> subCategories;
  final String? imageUrl;
}

/// Data ulasan pembeli untuk sebuah produk.
class ProductReview {
  const ProductReview({
    required this.author,
    required this.rating,
    required this.comment,
  });

  final String author;
  final double rating;
  final String comment;
}

/// Entity produk katalog Hakando untuk Beranda, Mall, Pencarian, dan Detail.
class ProductItem {
  const ProductItem({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryLabel,
    required this.subCategory,
    required this.price,
    required this.rating,
    required this.reviewCount,
    required this.soldCount,
    required this.stock,
    required this.description,
    this.variants = const ['Standar'],
    this.gallerySlideCount = 4,
    this.isBestSeller = false,
    this.reviews = const [],
    this.imageUrl,
  });

  final String id;
  final String name;
  final String categoryId;
  final String categoryLabel;
  final String subCategory;
  final int price;
  final double rating;
  final int reviewCount;
  final int soldCount;
  final int stock;
  final String description;
  final List<String> variants;
  final int gallerySlideCount;
  final bool isBestSeller;
  final List<ProductReview> reviews;
  final String? imageUrl;

  String get formattedPrice => formatRupiah(price);
}

/// Data slide banner promo pada Beranda.
class PromoBannerItem {
  const PromoBannerItem({
    required this.id,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.targetCategoryId,
  });

  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String targetCategoryId;
}
