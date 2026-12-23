import uuid
from decimal import Decimal

from django.contrib.auth import get_user_model
from django.utils.text import slugify
from rest_framework import serializers

from .models import CartItem, Category, DeliveryZone, Order, OrderItem, Product

User = get_user_model()


class UserSerializer(serializers.ModelSerializer):
    orders_count = serializers.SerializerMethodField()
    listings_count = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = [
            'id',
            'username',
            'email',
            'first_name',
            'last_name',
            'is_staff',
            'orders_count',
            'listings_count',
        ]
        read_only_fields = fields

    def get_orders_count(self, obj):
        return obj.orders.count()

    def get_listings_count(self, obj):
        return obj.products.filter(is_active=True).count()


class RegisterSerializer(serializers.Serializer):
    username = serializers.CharField(max_length=150)
    email = serializers.EmailField()
    password = serializers.CharField(min_length=6, write_only=True)
    first_name = serializers.CharField(
        max_length=150,
        required=False,
        allow_blank=True,
        default='',
    )
    last_name = serializers.CharField(
        max_length=150,
        required=False,
        allow_blank=True,
        default='',
    )

    def validate_username(self, value):
        cleaned = value.strip()
        if User.objects.filter(username__iexact=cleaned).exists():
            raise serializers.ValidationError('This username is already taken.')
        return cleaned

    def create(self, validated_data):
        return User.objects.create_user(
            username=validated_data['username'],
            email=validated_data['email'].strip(),
            password=validated_data['password'],
            first_name=validated_data.get('first_name', '').strip(),
            last_name=validated_data.get('last_name', '').strip(),
        )


class LoginSerializer(serializers.Serializer):
    username = serializers.CharField()
    password = serializers.CharField(write_only=True)


class DeliveryZoneSerializer(serializers.ModelSerializer):
    class Meta:
        model = DeliveryZone
        fields = [
            'id',
            'name',
            'code',
            'cities_covered',
            'delivery_fee',
            'estimated_days',
            'is_active',
        ]


class CategorySerializer(serializers.ModelSerializer):
    product_count = serializers.SerializerMethodField()

    class Meta:
        model = Category
        fields = [
            'id',
            'name',
            'slug',
            'icon_name',
            'description',
            'product_count',
        ]

    def get_product_count(self, obj):
        return obj.products.filter(is_active=True).count()


class ProductSerializer(serializers.ModelSerializer):
    seller_username = serializers.CharField(
        source='seller.username',
        read_only=True,
    )
    category = CategorySerializer(read_only=True)
    category_id = serializers.PrimaryKeyRelatedField(
        source='category',
        queryset=Category.objects.all(),
        write_only=True,
    )
    origin_zone = DeliveryZoneSerializer(read_only=True)
    origin_zone_id = serializers.PrimaryKeyRelatedField(
        source='origin_zone',
        queryset=DeliveryZone.objects.filter(is_active=True),
        write_only=True,
        required=False,
        allow_null=True,
    )

    class Meta:
        model = Product
        fields = [
            'id',
            'seller',
            'seller_username',
            'category',
            'category_id',
            'origin_zone',
            'origin_zone_id',
            'title',
            'slug',
            'description',
            'price',
            'original_price',
            'stock',
            'image_url',
            'accent_hex',
            'ships_nationwide',
            'is_featured',
            'is_active',
            'rating',
            'created_at',
            'updated_at',
        ]
        read_only_fields = [
            'id',
            'seller',
            'seller_username',
            'slug',
            'rating',
            'is_active',
            'created_at',
            'updated_at',
        ]

    def validate_price(self, value):
        if value <= Decimal('0.00'):
            raise serializers.ValidationError('Price must be greater than zero.')
        return value

    def validate_stock(self, value):
        if value < 0:
            raise serializers.ValidationError('Stock cannot be negative.')
        return value

    def validate(self, attrs):
        price = attrs.get('price', getattr(self.instance, 'price', None))
        original = attrs.get(
            'original_price',
            getattr(self.instance, 'original_price', None),
        )
        if original is not None and price is not None and original <= price:
            attrs['original_price'] = None
        return attrs

    def create(self, validated_data):
        base_slug = slugify(validated_data['title'])[:160] or 'item'
        slug = base_slug
        if Product.objects.filter(slug=slug).exists():
            slug = f'{base_slug}-{uuid.uuid4().hex[:6]}'
        validated_data['slug'] = slug
        return super().create(validated_data)


class CartItemSerializer(serializers.ModelSerializer):
    product = ProductSerializer(read_only=True)
    line_total = serializers.SerializerMethodField()

    class Meta:
        model = CartItem
        fields = ['id', 'product', 'quantity', 'line_total', 'added_at']

    def get_line_total(self, obj):
        return f'{(obj.product.price * obj.quantity):.2f}'


class OrderItemSerializer(serializers.ModelSerializer):
    class Meta:
        model = OrderItem
        fields = [
            'id',
            'product',
            'product_title',
            'unit_price',
            'quantity',
        ]


class OrderSerializer(serializers.ModelSerializer):
    delivery_zone = DeliveryZoneSerializer(read_only=True)
    items = OrderItemSerializer(many=True, read_only=True)

    class Meta:
        model = Order
        fields = [
            'id',
            'order_number',
            'delivery_zone',
            'recipient_name',
            'phone_number',
            'delivery_city',
            'delivery_address',
            'payment_method',
            'status',
            'subtotal',
            'delivery_fee',
            'total_amount',
            'notes',
            'items',
            'created_at',
            'updated_at',
        ]


class CheckoutSerializer(serializers.Serializer):
    delivery_zone_id = serializers.PrimaryKeyRelatedField(
        source='delivery_zone',
        queryset=DeliveryZone.objects.filter(is_active=True),
    )
    recipient_name = serializers.CharField(max_length=120)
    phone_number = serializers.CharField(max_length=40)
    delivery_city = serializers.CharField(max_length=100)
    delivery_address = serializers.CharField()
    payment_method = serializers.ChoiceField(
        choices=Order.PAYMENT_CHOICES,
        default=Order.PAYMENT_CASH,
    )
    notes = serializers.CharField(
        required=False,
        allow_blank=True,
        default='',
    )
