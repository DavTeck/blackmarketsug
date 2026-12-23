import 'product.dart';
import 'user.dart' show parseDouble, parseInt;

class CartItem {
  final int id;
  final Product product;
  final int quantity;
  final double lineTotal;

  const CartItem({
    required this.id,
    required this.product,
    required this.quantity,
    required this.lineTotal,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final productJson = json['product'] as Map<String, dynamic>;
    final qty = parseInt(json['quantity'], fallback: 1);
    final product = Product.fromJson(productJson);
    return CartItem(
      id: parseInt(json['id']),
      product: product,
      quantity: qty,
      lineTotal: json['line_total'] != null
          ? parseDouble(json['line_total'])
          : product.price * qty,
    );
  }
}

class CartState {
  final List<CartItem> items;
  final int itemCount;
  final double subtotal;

  const CartState({
    this.items = const [],
    this.itemCount = 0,
    this.subtotal = 0.0,
  });

  bool get isEmpty => items.isEmpty;

  factory CartState.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(CartItem.fromJson)
        .toList();
    return CartState(
      items: items,
      itemCount: parseInt(
        json['item_count'],
        fallback: items.fold<int>(0, (sum, item) => sum + item.quantity),
      ),
      subtotal: parseDouble(json['subtotal']),
    );
  }
}
