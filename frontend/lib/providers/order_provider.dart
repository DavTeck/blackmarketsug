import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../models/order.dart';
import '../services/api_client.dart';

class OrderProvider extends ChangeNotifier {
  final ApiClient apiClient;

  List<Order> _orders = const [];
  bool _loading = false;
  String? _error;

  OrderProvider({required this.apiClient});

  List<Order> get orders => _orders;
  bool get loading => _loading;
  String? get error => _error;

  void reset() {
    _orders = const [];
    _error = null;
    notifyListeners();
  }

  Future<void> loadOrders() async {
    if (apiClient.token == null) {
      reset();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await apiClient.get('/orders/');
      if (data is List) {
        _orders = data
            .whereType<Map<String, dynamic>>()
            .map(Order.fromJson)
            .toList();
      } else {
        _orders = const [];
      }
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Order> cancelOrder(int orderId) async {
    final data =
        await apiClient.post('/orders/$orderId/cancel/') as Map<String, dynamic>;
    final updated = Order.fromJson(data);
    _orders = _orders.map((o) => o.id == updated.id ? updated : o).toList();
    notifyListeners();
    return updated;
  }
}
