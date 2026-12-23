import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../models/cart.dart';
import '../models/order.dart';
import '../services/api_client.dart';

class CartProvider extends ChangeNotifier {
  final ApiClient apiClient;

  CartState _cart = const CartState();
  bool _loading = false;
  String? _error;

  CartProvider({required this.apiClient});

  CartState get cart => _cart;
  bool get loading => _loading;
  String? get error => _error;
  int get itemCount => _cart.itemCount;
  double get subtotal => _cart.subtotal;
  bool get isEmpty => _cart.isEmpty;

  void reset() {
    _cart = const CartState();
    _error = null;
    notifyListeners();
  }

  Future<void> loadCart() async {
    if (apiClient.token == null) {
      reset();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await apiClient.get('/cart/') as Map<String, dynamic>;
      _cart = CartState.fromJson(data);
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> addToCart({
    required int productId,
    int quantity = 1,
  }) async {
    final data = await apiClient.post(
      '/cart/items/',
      body: {
        'product_id': productId,
        'quantity': quantity,
      },
    ) as Map<String, dynamic>;
    _cart = CartState.fromJson(data);
    _error = null;
    notifyListeners();
  }

  Future<void> updateQuantity({
    required int cartItemId,
    required int quantity,
  }) async {
    final data = await apiClient.patch(
      '/cart/items/$cartItemId/',
      body: {'quantity': quantity},
    ) as Map<String, dynamic>;
    _cart = CartState.fromJson(data);
    _error = null;
    notifyListeners();
  }

  Future<void> removeItem(int cartItemId) async {
    final data =
        await apiClient.delete('/cart/items/$cartItemId/') as Map<String, dynamic>;
    _cart = CartState.fromJson(data);
    _error = null;
    notifyListeners();
  }

  Future<void> clearCart() async {
    await apiClient.delete('/cart/clear/');
    _cart = const CartState();
    _error = null;
    notifyListeners();
  }

  Future<Order> checkout({
    required int deliveryZoneId,
    required String recipientName,
    required String phoneNumber,
    required String deliveryCity,
    required String deliveryAddress,
    required String paymentMethod,
    String notes = '',
  }) async {
    final data = await apiClient.post(
      '/orders/checkout/',
      body: {
        'delivery_zone_id': deliveryZoneId,
        'recipient_name': recipientName.trim(),
        'phone_number': phoneNumber.trim(),
        'delivery_city': deliveryCity.trim(),
        'delivery_address': deliveryAddress.trim(),
        'payment_method': paymentMethod,
        'notes': notes.trim(),
      },
    ) as Map<String, dynamic>;

    final order = Order.fromJson(data);
    _cart = const CartState();
    _error = null;
    notifyListeners();
    return order;
  }
}
