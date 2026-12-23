from django.contrib import admin

from .models import CartItem, Category, DeliveryZone, Order, OrderItem, Product


@admin.register(DeliveryZone)
class DeliveryZoneAdmin(admin.ModelAdmin):
    list_display = ('name', 'code', 'delivery_fee', 'estimated_days', 'is_active')
    list_filter = ('is_active',)
    search_fields = ('name', 'code', 'cities_covered')


@admin.register(Category)
class CategoryAdmin(admin.ModelAdmin):
    list_display = ('name', 'slug', 'icon_name')
    prepopulated_fields = {'slug': ('name',)}
    search_fields = ('name', 'slug')


@admin.register(Product)
class ProductAdmin(admin.ModelAdmin):
    list_display = (
        'title',
        'category',
        'seller',
        'origin_zone',
        'price',
        'stock',
        'is_featured',
        'is_active',
    )
    list_filter = ('category', 'origin_zone', 'is_featured', 'is_active', 'ships_nationwide')
    search_fields = ('title', 'description', 'seller__username')
    prepopulated_fields = {'slug': ('title',)}


@admin.register(CartItem)
class CartItemAdmin(admin.ModelAdmin):
    list_display = ('user', 'product', 'quantity', 'added_at')
    search_fields = ('user__username', 'product__title')


class OrderItemInline(admin.TabularInline):
    model = OrderItem
    extra = 0
    readonly_fields = ('product', 'product_title', 'unit_price', 'quantity')


@admin.register(Order)
class OrderAdmin(admin.ModelAdmin):
    list_display = (
        'order_number',
        'buyer',
        'delivery_zone',
        'status',
        'payment_method',
        'total_amount',
        'created_at',
    )
    list_filter = ('status', 'payment_method', 'delivery_zone')
    search_fields = ('order_number', 'buyer__username', 'recipient_name', 'delivery_city')
    inlines = [OrderItemInline]
