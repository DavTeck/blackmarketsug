import 'category.dart';
import 'delivery_zone.dart';
import 'user.dart' show parseDouble, parseInt;

class Product {
  final int id;
  final int sellerId;
  final String sellerUsername;
  final Category category;
  final DeliveryZone? originZone;
  final String title;
  final String slug;
  final String description;
  final double price;
  final double? originalPrice;
  final int stock;
  final String imageUrl;
  final String accentHex;
  final bool shipsNationwide;
  final bool isFeatured;
  final bool isActive;
  final double rating;
  final DateTime? createdAt;

  const Product({
    required this.id,
    required this.sellerId,
    required this.sellerUsername,
    required this.category,
    this.originZone,
    required this.title,
    required this.slug,
    required this.description,
    required this.price,
    this.originalPrice,
    required this.stock,
    this.imageUrl = '',
    this.accentHex = '#F5A623',
    this.shipsNationwide = true,
    this.isFeatured = false,
    this.isActive = true,
    this.rating = 4.6,
    this.createdAt,
  });

  bool get hasDiscount =>
      originalPrice != null && originalPrice! > price && originalPrice! > 0;

  int get discountPercent {
    if (!hasDiscount) return 0;
    return (((originalPrice! - price) / originalPrice!) * 100).round();
  }

  bool get inStock => stock > 0;

  factory Product.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['category'];
    final zoneJson = json['origin_zone'];
    final originalRaw = json['original_price'];
    final parsedOriginal =
        originalRaw == null ? null : parseDouble(originalRaw);

    return Product(
      id: parseInt(json['id']),
      sellerId: parseInt(json['seller']),
      sellerUsername: (json['seller_username'] ?? 'seller').toString(),
      category: categoryJson is Map<String, dynamic>
          ? Category.fromJson(categoryJson)
          : Category(
              id: parseInt(categoryJson),
              name: 'General',
              slug: 'general',
              iconName: 'shopping_bag',
            ),
      originZone: zoneJson is Map<String, dynamic>
          ? DeliveryZone.fromJson(zoneJson)
          : null,
      title: (json['title'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: parseDouble(json['price']),
      originalPrice:
          parsedOriginal != null && parsedOriginal > 0 ? parsedOriginal : null,
      stock: parseInt(json['stock']),
      imageUrl: (json['image_url'] ?? '').toString(),
      accentHex: (json['accent_hex'] ?? '#F5A623').toString(),
      shipsNationwide: json['ships_nationwide'] != false,
      isFeatured: json['is_featured'] == true,
      isActive: json['is_active'] != false,
      rating: parseDouble(json['rating'], fallback: 4.6),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
