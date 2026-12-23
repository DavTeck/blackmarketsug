import uuid
from decimal import Decimal

from django.contrib.auth import get_user_model
from django.db import models
from django.utils import timezone

User = get_user_model()


class DeliveryZone(models.Model):
    name = models.CharField(max_length=100)
    code = models.CharField(max_length=20, unique=True)
    cities_covered = models.CharField(max_length=255)
    delivery_fee = models.DecimalField(max_digits=10, decimal_places=2)
    estimated_days = models.CharField(max_length=60)
    is_active = models.BooleanField(default=True)

    class Meta:
        ordering = ['delivery_fee', 'name']

    def __str__(self) -> str:
        return f'{self.name} ({self.code})'


class Category(models.Model):
    name = models.CharField(max_length=80)
    slug = models.SlugField(unique=True)
    icon_name = models.CharField(max_length=40, default='shopping_bag')
    description = models.TextField(blank=True)

    class Meta:
        ordering = ['name']
        verbose_name_plural = 'categories'

    def __str__(self) -> str:
        return self.name


class Product(models.Model):
    seller = models.ForeignKey(
        User,
        related_name='products',
        on_delete=models.CASCADE,
    )
    category = models.ForeignKey(
        Category,
        related_name='products',
        on_delete=models.PROTECT,
    )
    origin_zone = models.ForeignKey(
        DeliveryZone,
        related_name='origin_products',
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
    )
    title = models.CharField(max_length=160)
    slug = models.SlugField(max_length=190, unique=True)
    description = models.TextField()
    price = models.DecimalField(max_digits=10, decimal_places=2)
    original_price = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        null=True,
        blank=True,
    )
    stock = models.PositiveIntegerField(default=1)
    image_url = models.URLField(blank=True)
    accent_hex = models.CharField(max_length=12, default='#F5A623')
    ships_nationwide = models.BooleanField(default=True)
    is_featured = models.BooleanField(default=False)
    is_active = models.BooleanField(default=True)
    rating = models.DecimalField(
        max_digits=3,
        decimal_places=2,
        default=Decimal('4.60'),
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self) -> str:
        return self.title


class CartItem(models.Model):
    user = models.ForeignKey(
        User,
        related_name='cart_items',
        on_delete=models.CASCADE,
    )
    product = models.ForeignKey(
        Product,
        related_name='cart_entries',
        on_delete=models.CASCADE,
    )
    quantity = models.PositiveIntegerField(default=1)
    added_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-added_at']
        constraints = [
            models.UniqueConstraint(
                fields=['user', 'product'],
                name='unique_user_product_cart_item',
            )
        ]

    def __str__(self) -> str:
        return f'{self.user.username} - {self.product.title} x{self.quantity}'


class Order(models.Model):
    PAYMENT_CASH = 'CASH_ON_DELIVERY'
    PAYMENT_MOBILE = 'MOBILE_MONEY'
    PAYMENT_CARD = 'CARD'
    PAYMENT_CHOICES = [
        (PAYMENT_CASH, 'Cash on Delivery'),
        (PAYMENT_MOBILE, 'Mobile Money'),
        (PAYMENT_CARD, 'Card'),
    ]

    STATUS_PENDING = 'PENDING'
    STATUS_CONFIRMED = 'CONFIRMED'
    STATUS_IN_TRANSIT = 'IN_TRANSIT'
    STATUS_DELIVERED = 'DELIVERED'
    STATUS_CANCELLED = 'CANCELLED'
    STATUS_CHOICES = [
        (STATUS_PENDING, 'Pending'),
        (STATUS_CONFIRMED, 'Confirmed'),
        (STATUS_IN_TRANSIT, 'In Transit'),
        (STATUS_DELIVERED, 'Delivered'),
        (STATUS_CANCELLED, 'Cancelled'),
    ]

    order_number = models.CharField(max_length=32, unique=True, blank=True)
    buyer = models.ForeignKey(
        User,
        related_name='orders',
        on_delete=models.CASCADE,
    )
    delivery_zone = models.ForeignKey(
        DeliveryZone,
        related_name='orders',
        on_delete=models.PROTECT,
    )
    recipient_name = models.CharField(max_length=120)
    phone_number = models.CharField(max_length=40)
    delivery_city = models.CharField(max_length=100)
    delivery_address = models.TextField()
    payment_method = models.CharField(
        max_length=24,
        choices=PAYMENT_CHOICES,
        default=PAYMENT_CASH,
    )
    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default=STATUS_PENDING,
    )
    subtotal = models.DecimalField(max_digits=10, decimal_places=2)
    delivery_fee = models.DecimalField(max_digits=10, decimal_places=2)
    total_amount = models.DecimalField(max_digits=10, decimal_places=2)
    notes = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def save(self, *args, **kwargs):
        if not self.order_number:
            year = timezone.now().year
            suffix = uuid.uuid4().hex[:6].upper()
            self.order_number = f'BM-{year}-{suffix}'
        super().save(*args, **kwargs)

    def __str__(self) -> str:
        return self.order_number


class OrderItem(models.Model):
    order = models.ForeignKey(
        Order,
        related_name='items',
        on_delete=models.CASCADE,
    )
    product = models.ForeignKey(
        Product,
        related_name='order_items',
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
    )
    product_title = models.CharField(max_length=160)
    unit_price = models.DecimalField(max_digits=10, decimal_places=2)
    quantity = models.PositiveIntegerField()

    def __str__(self) -> str:
        return f'{self.order.order_number} - {self.product_title} x{self.quantity}'
