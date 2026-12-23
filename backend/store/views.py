from decimal import Decimal

from django.contrib.auth import authenticate
from django.db import models, transaction
from django.shortcuts import get_object_or_404
from rest_framework import generics, status
from rest_framework.authtoken.models import Token
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import CartItem, Category, DeliveryZone, Order, OrderItem, Product
from .serializers import (
    CartItemSerializer,
    CategorySerializer,
    CheckoutSerializer,
    DeliveryZoneSerializer,
    LoginSerializer,
    OrderSerializer,
    ProductSerializer,
    RegisterSerializer,
    UserSerializer,
)


def _build_cart_payload(user):
    items = (
        CartItem.objects.filter(user=user)
        .select_related('product', 'product__category', 'product__origin_zone', 'product__seller')
        .order_by('-added_at')
    )
    item_count = sum(item.quantity for item in items)
    subtotal = sum(
        (item.product.price * item.quantity for item in items),
        Decimal('0.00'),
    )
    return {
        'items': CartItemSerializer(items, many=True).data,
        'item_count': item_count,
        'subtotal': f'{subtotal:.2f}',
    }


@api_view(['GET'])
@permission_classes([AllowAny])
def health_view(request):
    return Response({'status': 'ok', 'service': 'blackmarket-api'})


class RegisterView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        token, _ = Token.objects.get_or_create(user=user)
        return Response(
            {
                'token': token.key,
                'user': UserSerializer(user).data,
            },
            status=status.HTTP_201_CREATED,
        )


class LoginView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = authenticate(
            request=request,
            username=serializer.validated_data['username'].strip(),
            password=serializer.validated_data['password'],
        )
        if user is None:
            return Response(
                {'detail': 'Invalid username or password.'},
                status=status.HTTP_401_UNAUTHORIZED,
            )
        token, _ = Token.objects.get_or_create(user=user)
        return Response(
            {
                'token': token.key,
                'user': UserSerializer(user).data,
            }
        )


class LogoutView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        Token.objects.filter(user=request.user).delete()
        return Response({'detail': 'Signed out.'})


class MeView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(UserSerializer(request.user).data)


class DeliveryZoneListView(generics.ListAPIView):
    permission_classes = [AllowAny]
    serializer_class = DeliveryZoneSerializer

    def get_queryset(self):
        return DeliveryZone.objects.filter(is_active=True).order_by(
            'delivery_fee',
            'name',
        )


class CategoryListView(generics.ListAPIView):
    permission_classes = [AllowAny]
    serializer_class = CategorySerializer
    queryset = Category.objects.all().order_by('name')


class ProductListCreateView(generics.ListCreateAPIView):
    serializer_class = ProductSerializer

    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsAuthenticated()]
        return [AllowAny()]

    def get_queryset(self):
        qs = Product.objects.filter(is_active=True).select_related(
            'seller',
            'category',
            'origin_zone',
        )
        params = self.request.query_params

        category_slug = params.get('category', '').strip()
        if category_slug:
            qs = qs.filter(category__slug=category_slug)

        search = params.get('search', '').strip()
        if search:
            qs = qs.filter(
                models.Q(title__icontains=search)
                | models.Q(description__icontains=search)
                | models.Q(category__name__icontains=search)
            )

        zone_param = params.get('zone', '').strip()
        if zone_param:
            if zone_param.isdigit():
                qs = qs.filter(origin_zone_id=int(zone_param))
            else:
                qs = qs.filter(origin_zone__code__iexact=zone_param)

        if params.get('featured', '').lower() == 'true':
            qs = qs.filter(is_featured=True)

        if params.get('mine', '').lower() == 'true':
            if self.request.user.is_authenticated:
                qs = qs.filter(seller=self.request.user)
            else:
                return qs.none()

        sort = params.get('sort', 'newest').strip()
        if sort == 'price_asc':
            qs = qs.order_by('price', '-created_at')
        elif sort == 'price_desc':
            qs = qs.order_by('-price', '-created_at')
        elif sort == 'rating':
            qs = qs.order_by('-rating', '-created_at')
        else:
            qs = qs.order_by('-created_at')

        return qs

    def perform_create(self, serializer):
        serializer.save(seller=self.request.user)


class ProductDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = ProductSerializer
    queryset = Product.objects.filter(is_active=True).select_related(
        'seller',
        'category',
        'origin_zone',
    )

    def get_permissions(self):
        if self.request.method in ('PATCH', 'PUT', 'DELETE'):
            return [IsAuthenticated()]
        return [AllowAny()]

    def _ensure_owner_or_staff(self, product):
        if product.seller != self.request.user and not self.request.user.is_staff:
            return Response(
                {'detail': 'You do not have permission to modify this listing.'},
                status=status.HTTP_403_FORBIDDEN,
            )
        return None

    def update(self, request, *args, **kwargs):
        product = self.get_object()
        denied = self._ensure_owner_or_staff(product)
        if denied is not None:
            return denied
        return super().update(request, *args, **kwargs)

    def destroy(self, request, *args, **kwargs):
        product = self.get_object()
        denied = self._ensure_owner_or_staff(product)
        if denied is not None:
            return denied
        product.is_active = False
        product.save(update_fields=['is_active', 'updated_at'])
        return Response(status=status.HTTP_204_NO_CONTENT)


class CartView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(_build_cart_payload(request.user))


class CartAddItemView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        product_id = request.data.get('product_id')
        try:
            quantity = int(request.data.get('quantity', 1))
        except (TypeError, ValueError):
            return Response(
                {'detail': 'Quantity must be a valid integer.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if quantity < 1:
            return Response(
                {'detail': 'Quantity must be at least 1.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        product = get_object_or_404(Product, pk=product_id, is_active=True)
        if product.stock < 1:
            return Response(
                {'detail': f'"{product.title}" is currently out of stock.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        cart_item, created = CartItem.objects.get_or_create(
            user=request.user,
            product=product,
            defaults={'quantity': quantity},
        )
        if not created:
            new_qty = cart_item.quantity + quantity
            if new_qty > product.stock:
                return Response(
                    {
                        'detail': (
                            f'Only {product.stock} unit(s) of "{product.title}" '
                            'are available in stock.'
                        )
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )
            cart_item.quantity = new_qty
            cart_item.save(update_fields=['quantity'])
        elif quantity > product.stock:
            cart_item.delete()
            return Response(
                {
                    'detail': (
                        f'Only {product.stock} unit(s) of "{product.title}" '
                        'are available in stock.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        return Response(_build_cart_payload(request.user))


class CartItemDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def patch(self, request, pk):
        cart_item = get_object_or_404(
            CartItem,
            pk=pk,
            user=request.user,
        )
        try:
            quantity = int(request.data.get('quantity'))
        except (TypeError, ValueError):
            return Response(
                {'detail': 'Quantity must be a valid integer.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if quantity <= 0:
            cart_item.delete()
            return Response(_build_cart_payload(request.user))

        if quantity > cart_item.product.stock:
            return Response(
                {
                    'detail': (
                        f'Only {cart_item.product.stock} unit(s) of '
                        f'"{cart_item.product.title}" are available.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        cart_item.quantity = quantity
        cart_item.save(update_fields=['quantity'])
        return Response(_build_cart_payload(request.user))

    def delete(self, request, pk):
        cart_item = get_object_or_404(
            CartItem,
            pk=pk,
            user=request.user,
        )
        cart_item.delete()
        return Response(_build_cart_payload(request.user))


class CartClearView(APIView):
    permission_classes = [IsAuthenticated]

    def delete(self, request):
        CartItem.objects.filter(user=request.user).delete()
        return Response(_build_cart_payload(request.user))


class OrderListView(generics.ListAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = OrderSerializer

    def get_queryset(self):
        return (
            Order.objects.filter(buyer=self.request.user)
            .select_related('delivery_zone')
            .prefetch_related('items')
            .order_by('-created_at')
        )


class OrderDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        order = get_object_or_404(
            Order.objects.select_related('delivery_zone').prefetch_related('items'),
            pk=pk,
        )
        if order.buyer != request.user and not request.user.is_staff:
            return Response(
                {'detail': 'Not authorized to view this order.'},
                status=status.HTTP_403_FORBIDDEN,
            )
        return Response(OrderSerializer(order).data)


class OrderCheckoutView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        serializer = CheckoutSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data

        with transaction.atomic():
            cart_items = list(
                CartItem.objects.select_for_update()
                .filter(user=request.user)
                .select_related('product')
            )
            if not cart_items:
                return Response(
                    {'detail': 'Your cart is empty.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            subtotal = Decimal('0.00')
            for entry in cart_items:
                product = Product.objects.select_for_update().get(pk=entry.product_id)
                if not product.is_active:
                    return Response(
                        {'detail': f'"{product.title}" is no longer available.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )
                if entry.quantity > product.stock:
                    return Response(
                        {
                            'detail': (
                                f'Insufficient stock for "{product.title}". '
                                f'Available: {product.stock}.'
                            )
                        },
                        status=status.HTTP_400_BAD_REQUEST,
                    )
                subtotal += product.price * entry.quantity

            zone = data['delivery_zone']
            delivery_fee = zone.delivery_fee
            total_amount = subtotal + delivery_fee

            order = Order.objects.create(
                buyer=request.user,
                delivery_zone=zone,
                recipient_name=data['recipient_name'].strip(),
                phone_number=data['phone_number'].strip(),
                delivery_city=data['delivery_city'].strip(),
                delivery_address=data['delivery_address'].strip(),
                payment_method=data['payment_method'],
                status=Order.STATUS_PENDING,
                subtotal=subtotal,
                delivery_fee=delivery_fee,
                total_amount=total_amount,
                notes=data.get('notes', '').strip(),
            )

            for entry in cart_items:
                product = Product.objects.select_for_update().get(pk=entry.product_id)
                OrderItem.objects.create(
                    order=order,
                    product=product,
                    product_title=product.title,
                    unit_price=product.price,
                    quantity=entry.quantity,
                )
                product.stock -= entry.quantity
                product.save(update_fields=['stock', 'updated_at'])

            CartItem.objects.filter(user=request.user).delete()

        order = (
            Order.objects.select_related('delivery_zone')
            .prefetch_related('items')
            .get(pk=order.pk)
        )
        return Response(
            OrderSerializer(order).data,
            status=status.HTTP_201_CREATED,
        )


class OrderCancelView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        with transaction.atomic():
            order = get_object_or_404(
                Order.objects.select_for_update()
                .select_related('delivery_zone')
                .prefetch_related('items'),
                pk=pk,
            )
            if order.buyer != request.user and not request.user.is_staff:
                return Response(
                    {'detail': 'Not authorized to cancel this order.'},
                    status=status.HTTP_403_FORBIDDEN,
                )
            if order.status != Order.STATUS_PENDING:
                return Response(
                    {'detail': 'Only pending orders can be cancelled.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            order.status = Order.STATUS_CANCELLED
            order.save(update_fields=['status', 'updated_at'])

            for item in order.items.all():
                if item.product_id is not None:
                    Product.objects.filter(pk=item.product_id).update(
                        stock=models.F('stock') + item.quantity
                    )

        return Response(OrderSerializer(order).data)
