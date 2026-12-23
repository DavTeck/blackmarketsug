import 'delivery_zone.dart';
import 'user.dart' show parseDouble, parseInt;

class OrderItem {
  final int id;
  final int? productId;
  final String productTitle;
  final double unitPrice;
  final int quantity;

  const OrderItem({
    required this.id,
    this.productId,
    required this.productTitle,
    required this.unitPrice,
    required this.quantity,
  });

  double get lineTotal => unitPrice * quantity;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: parseInt(json['id']),
      productId: json['product'] == null ? null : parseInt(json['product']),
      productTitle: (json['product_title'] ?? '').toString(),
      unitPrice: parseDouble(json['unit_price']),
      quantity: parseInt(json['quantity'], fallback: 1),
    );
  }
}

class Order {
  final int id;
  final String orderNumber;
  final DeliveryZone? deliveryZone;
  final String recipientName;
  final String phoneNumber;
  final String deliveryCity;
  final String deliveryAddress;
  final String paymentMethod;
  final String status;
  final double subtotal;
  final double deliveryFee;
  final double totalAmount;
  final String notes;
  final List<OrderItem> items;
  final DateTime? createdAt;

  const Order({
    required this.id,
    required this.orderNumber,
    this.deliveryZone,
    required this.recipientName,
    required this.phoneNumber,
    required this.deliveryCity,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.status,
    required this.subtotal,
    required this.deliveryFee,
    required this.totalAmount,
    this.notes = '',
    this.items = const [],
    this.createdAt,
  });

  bool get canCancel => status == 'PENDING';

  String get paymentLabel {
    switch (paymentMethod) {
      case 'CASH_ON_DELIVERY':
        return 'Cash on Delivery';
      case 'MOBILE_MONEY':
        return 'Mobile Money';
      case 'CARD':
        return 'Card';
      default:
        return paymentMethod;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'PENDING':
        return 'Pending';
      case 'CONFIRMED':
        return 'Confirmed';
      case 'IN_TRANSIT':
        return 'In Transit';
      case 'DELIVERED':
        return 'Delivered';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    final zoneJson = json['delivery_zone'];
    final rawItems = (json['items'] as List?) ?? const [];

    return Order(
      id: parseInt(json['id']),
      orderNumber: (json['order_number'] ?? '').toString(),
      deliveryZone: zoneJson is Map<String, dynamic>
          ? DeliveryZone.fromJson(zoneJson)
          : null,
      recipientName: (json['recipient_name'] ?? '').toString(),
      phoneNumber: (json['phone_number'] ?? '').toString(),
      deliveryCity: (json['delivery_city'] ?? '').toString(),
      deliveryAddress: (json['delivery_address'] ?? '').toString(),
      paymentMethod: (json['payment_method'] ?? 'CASH_ON_DELIVERY').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      subtotal: parseDouble(json['subtotal']),
      deliveryFee: parseDouble(json['delivery_fee']),
      totalAmount: parseDouble(json['total_amount']),
      notes: (json['notes'] ?? '').toString(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(OrderItem.fromJson)
          .toList(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
