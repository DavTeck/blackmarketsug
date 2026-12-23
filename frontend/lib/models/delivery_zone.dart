import 'user.dart' show parseDouble, parseInt;

class DeliveryZone {
  final int id;
  final String name;
  final String code;
  final String citiesCovered;
  final double deliveryFee;
  final String estimatedDays;
  final bool isActive;

  const DeliveryZone({
    required this.id,
    required this.name,
    required this.code,
    required this.citiesCovered,
    required this.deliveryFee,
    required this.estimatedDays,
    this.isActive = true,
  });

  factory DeliveryZone.fromJson(Map<String, dynamic> json) {
    return DeliveryZone(
      id: parseInt(json['id']),
      name: (json['name'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      citiesCovered: (json['cities_covered'] ?? '').toString(),
      deliveryFee: parseDouble(json['delivery_fee']),
      estimatedDays: (json['estimated_days'] ?? '').toString(),
      isActive: json['is_active'] != false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeliveryZone &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
