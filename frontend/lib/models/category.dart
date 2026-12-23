import 'user.dart' show parseInt;

class Category {
  final int id;
  final String name;
  final String slug;
  final String iconName;
  final String description;
  final int productCount;

  const Category({
    required this.id,
    required this.name,
    required this.slug,
    required this.iconName,
    this.description = '',
    this.productCount = 0,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: parseInt(json['id']),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      iconName: (json['icon_name'] ?? 'shopping_bag').toString(),
      description: (json['description'] ?? '').toString(),
      productCount: parseInt(json['product_count']),
    );
  }
}
