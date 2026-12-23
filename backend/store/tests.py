from decimal import Decimal

from django.contrib.auth import get_user_model
from rest_framework import status
from rest_framework.test import APITestCase

from store.models import Category, DeliveryZone, Order, Product

User = get_user_model()


class StoreApiTests(APITestCase):
    def setUp(self):
        self.zone_metro = DeliveryZone.objects.create(
            name='Central Metro',
            code='CM',
            cities_covered='Capital City, Midtown',
            delivery_fee=Decimal('3.50'),
            estimated_days='Same day - 1 day',
        )
        self.zone_coast = DeliveryZone.objects.create(
            name='Coastal Hub',
            code='CH',
            cities_covered='Harbor City, Bayview',
            delivery_fee=Decimal('5.00'),
            estimated_days='1 - 2 business days',
        )
        self.cat_tech = Category.objects.create(
            name='Electronics',
            slug='electronics',
            icon_name='headphones',
        )
        self.cat_wear = Category.objects.create(
            name='Streetwear',
            slug='streetwear',
            icon_name='checkroom',
        )

        self.seller = User.objects.create_user(
            username='seller1',
            email='seller1@example.com',
            password='password123',
        )
        self.buyer = User.objects.create_user(
            username='buyer1',
            email='buyer1@example.com',
            password='password123',
        )

        self.product = Product.objects.create(
            seller=self.seller,
            category=self.cat_tech,
            origin_zone=self.zone_metro,
            title='Wireless ANC Headphones',
            slug='wireless-anc-headphones',
            description='Crisp studio sound.',
            price=Decimal('100.00'),
            original_price=Decimal('125.00'),
            stock=5,
            is_featured=True,
        )

    def _auth_as(self, user):
        self.client.force_authenticate(user=user)

    def test_health_endpoint(self):
        res = self.client.get('/api/health/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['status'], 'ok')

    def test_register_login_me_logout_flow(self):
        reg = self.client.post(
            '/api/auth/register/',
            {
                'username': 'newuser',
                'email': 'newuser@example.com',
                'password': 'secretpassword',
                'first_name': 'New',
                'last_name': 'User',
            },
            format='json',
        )
        self.assertEqual(reg.status_code, status.HTTP_201_CREATED)
        token = reg.data['token']

        login = self.client.post(
            '/api/auth/login/',
            {'username': 'newuser', 'password': 'secretpassword'},
            format='json',
        )
        self.assertEqual(login.status_code, status.HTTP_200_OK)
        self.assertEqual(login.data['token'], token)

        self.client.credentials(HTTP_AUTHORIZATION=f'Token {token}')
        me = self.client.get('/api/auth/me/')
        self.assertEqual(me.status_code, status.HTTP_200_OK)
        self.assertEqual(me.data['username'], 'newuser')

        logout = self.client.post('/api/auth/logout/')
        self.assertEqual(logout.status_code, status.HTTP_200_OK)

        me_after = self.client.get('/api/auth/me/')
        self.assertEqual(me_after.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_catalog_filters_and_search(self):
        zones = self.client.get('/api/zones/')
        self.assertEqual(len(zones.data), 2)

        categories = self.client.get('/api/categories/')
        self.assertEqual(len(categories.data), 2)

        filtered = self.client.get('/api/products/?category=electronics&search=ANC')
        self.assertEqual(filtered.status_code, status.HTTP_200_OK)
        self.assertEqual(len(filtered.data), 1)

        empty = self.client.get('/api/products/?category=streetwear')
        self.assertEqual(len(empty.data), 0)

    def test_seller_create_update_and_permissions(self):
        self._auth_as(self.seller)
        create = self.client.post(
            '/api/products/',
            {
                'title': 'Heavy Fleece Hoodie',
                'description': 'Soft 450gsm cotton.',
                'price': '55.00',
                'stock': 10,
                'category_id': self.cat_wear.id,
                'origin_zone_id': self.zone_metro.id,
            },
            format='json',
        )
        self.assertEqual(create.status_code, status.HTTP_201_CREATED)
        pid = create.data['id']

        # Another user cannot edit or delete seller's product
        self._auth_as(self.buyer)
        denied_patch = self.client.patch(
            f'/api/products/{pid}/',
            {'price': '1.00'},
            format='json',
        )
        self.assertEqual(denied_patch.status_code, status.HTTP_403_FORBIDDEN)

        denied_del = self.client.delete(f'/api/products/{pid}/')
        self.assertEqual(denied_del.status_code, status.HTTP_403_FORBIDDEN)

        # Owner can update and soft-delete
        self._auth_as(self.seller)
        ok_patch = self.client.patch(
            f'/api/products/{pid}/',
            {'price': '49.00'},
            format='json',
        )
        self.assertEqual(ok_patch.status_code, status.HTTP_200_OK)
        self.assertEqual(ok_patch.data['price'], '49.00')

        ok_del = self.client.delete(f'/api/products/{pid}/')
        self.assertEqual(ok_del.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(Product.objects.get(pk=pid).is_active)

    def test_cart_stock_limits_checkout_and_cancel_restores_stock(self):
        self._auth_as(self.buyer)

        # Exceeding stock is rejected
        too_many = self.client.post(
            '/api/cart/items/',
            {'product_id': self.product.id, 'quantity': 9},
            format='json',
        )
        self.assertEqual(too_many.status_code, status.HTTP_400_BAD_REQUEST)

        # Add 2 items
        add_res = self.client.post(
            '/api/cart/items/',
            {'product_id': self.product.id, 'quantity': 2},
            format='json',
        )
        self.assertEqual(add_res.status_code, status.HTTP_200_OK)
        self.assertEqual(add_res.data['item_count'], 2)
        self.assertEqual(add_res.data['subtotal'], '200.00')
        item_id = add_res.data['items'][0]['id']

        # Update to 3 items
        patch_res = self.client.patch(
            f'/api/cart/items/{item_id}/',
            {'quantity': 3},
            format='json',
        )
        self.assertEqual(patch_res.status_code, status.HTTP_200_OK)
        self.assertEqual(patch_res.data['subtotal'], '300.00')

        # Checkout atomically to Coastal Hub ($5.00 delivery)
        checkout = self.client.post(
            '/api/orders/checkout/',
            {
                'delivery_zone_id': self.zone_coast.id,
                'recipient_name': 'Buyer One',
                'phone_number': '+10005559999',
                'delivery_city': 'Harbor City',
                'delivery_address': '101 Dock Road',
                'payment_method': 'MOBILE_MONEY',
            },
            format='json',
        )
        self.assertEqual(checkout.status_code, status.HTTP_201_CREATED)
        self.assertEqual(checkout.data['subtotal'], '300.00')
        self.assertEqual(checkout.data['delivery_fee'], '5.00')
        self.assertEqual(checkout.data['total_amount'], '305.00')
        order_id = checkout.data['id']

        # Stock decremented and cart cleared
        self.product.refresh_from_db()
        self.assertEqual(self.product.stock, 2)
        cart_after = self.client.get('/api/cart/')
        self.assertEqual(cart_after.data['item_count'], 0)

        # Cancel restores stock
        cancel = self.client.post(f'/api/orders/{order_id}/cancel/')
        self.assertEqual(cancel.status_code, status.HTTP_200_OK)
        self.assertEqual(cancel.data['status'], Order.STATUS_CANCELLED)
        self.product.refresh_from_db()
        self.assertEqual(self.product.stock, 5)
