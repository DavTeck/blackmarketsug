import 'dart:convert';

import 'package:blackmarket_app/main.dart';
import 'package:blackmarket_app/models/delivery_zone.dart';
import 'package:blackmarket_app/models/order.dart';
import 'package:blackmarket_app/models/product.dart';
import 'package:blackmarket_app/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Model parsing (DRF Decimal strings)', () {
    test('parses DeliveryZone', () {
      final zone = DeliveryZone.fromJson({
        'id': 1,
        'name': 'Central Metro',
        'code': 'CM',
        'cities_covered': 'Capital City, Midtown, Northgate',
        'delivery_fee': '3.50',
        'estimated_days': 'Same day - 1 day',
        'is_active': true,
      });

      expect(zone.id, 1);
      expect(zone.code, 'CM');
      expect(zone.deliveryFee, closeTo(3.50, 0.001));
    });

    test('parses Product with discount', () {
      final product = Product.fromJson({
        'id': 10,
        'seller': 2,
        'seller_username': 'demo',
        'category': {
          'id': 3,
          'name': 'Electronics',
          'slug': 'electronics',
          'icon_name': 'headphones',
          'product_count': 4,
        },
        'origin_zone': {
          'id': 1,
          'name': 'Central Metro',
          'code': 'CM',
          'cities_covered': 'Capital City',
          'delivery_fee': '3.50',
          'estimated_days': 'Same day - 1 day',
        },
        'title': 'Studio Wireless Headphones',
        'slug': 'studio-wireless-headphones',
        'description': 'Crisp ANC audio.',
        'price': '80.00',
        'original_price': '100.00',
        'stock': 12,
        'accent_hex': '#38BDF8',
        'ships_nationwide': true,
        'is_featured': true,
        'is_active': true,
        'rating': '4.80',
      });

      expect(product.hasDiscount, isTrue);
      expect(product.discountPercent, 20);
      expect(product.price, closeTo(80.0, 0.001));
      expect(product.rating, closeTo(4.8, 0.001));
    });

    test('parses Order and OrderItems', () {
      final order = Order.fromJson({
        'id': 5,
        'order_number': 'BM-2026-000123',
        'delivery_zone': {
          'id': 2,
          'name': 'Coastal Hub',
          'code': 'CH',
          'cities_covered': 'Harbor City, Bayview',
          'delivery_fee': '5.00',
          'estimated_days': '1 - 2 business days',
        },
        'recipient_name': 'Alex Rivera',
        'phone_number': '+10005551234',
        'delivery_city': 'Harbor City',
        'delivery_address': '42 Pier Ave',
        'payment_method': 'MOBILE_MONEY',
        'status': 'PENDING',
        'subtotal': '80.00',
        'delivery_fee': '5.00',
        'total_amount': '85.00',
        'items': [
          {
            'id': 1,
            'product': 10,
            'product_title': 'Studio Wireless Headphones',
            'unit_price': '80.00',
            'quantity': 1,
          }
        ],
      });

      expect(order.canCancel, isTrue);
      expect(order.paymentLabel, 'Mobile Money');
      expect(order.totalAmount, closeTo(85.0, 0.001));
      expect(order.items.single.lineTotal, closeTo(80.0, 0.001));
    });
  });

  testWidgets('BlackMarketApp shell renders catalog from mock API',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/zones/')) {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'name': 'Central Metro',
              'code': 'CM',
              'cities_covered': 'Capital City, Midtown',
              'delivery_fee': '3.50',
              'estimated_days': 'Same day - 1 day',
              'is_active': true,
            }
          ]),
          200,
        );
      }
      if (path.endsWith('/categories/')) {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'name': 'Streetwear',
              'slug': 'streetwear',
              'icon_name': 'checkroom',
              'description': 'Everyday apparel',
              'product_count': 1,
            }
          ]),
          200,
        );
      }
      if (path.endsWith('/products/')) {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'seller': 1,
              'seller_username': 'demo',
              'category': {
                'id': 1,
                'name': 'Streetwear',
                'slug': 'streetwear',
                'icon_name': 'checkroom',
                'product_count': 1,
              },
              'origin_zone': {
                'id': 1,
                'name': 'Central Metro',
                'code': 'CM',
                'cities_covered': 'Capital City',
                'delivery_fee': '3.50',
                'estimated_days': 'Same day - 1 day',
              },
              'title': 'Heavyweight Zip Hoodie',
              'slug': 'heavyweight-zip-hoodie',
              'description': 'Warm 450gsm fleece.',
              'price': '54.00',
              'original_price': '68.00',
              'stock': 8,
              'accent_hex': '#F5A623',
              'ships_nationwide': true,
              'is_featured': true,
              'is_active': true,
              'rating': '4.90',
            }
          ]),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    final client = ApiClient(httpClient: mockHttp);
    await tester.pumpWidget(BlackMarketApp(apiClientOverride: client));
    await tester.pumpAndSettle();

    expect(find.text('BLACKMARKET'), findsOneWidget);
    expect(find.text('Heavyweight Zip Hoodie'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
    expect(find.text('Sell'), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
