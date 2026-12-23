from django.urls import path

from . import views

urlpatterns = [
    path('health/', views.health_view, name='health'),
    path('auth/register/', views.RegisterView.as_view(), name='auth-register'),
    path('auth/login/', views.LoginView.as_view(), name='auth-login'),
    path('auth/logout/', views.LogoutView.as_view(), name='auth-logout'),
    path('auth/me/', views.MeView.as_view(), name='auth-me'),
    path('zones/', views.DeliveryZoneListView.as_view(), name='zone-list'),
    path('categories/', views.CategoryListView.as_view(), name='category-list'),
    path('products/', views.ProductListCreateView.as_view(), name='product-list-create'),
    path('products/<int:pk>/', views.ProductDetailView.as_view(), name='product-detail'),
    path('cart/', views.CartView.as_view(), name='cart'),
    path('cart/items/', views.CartAddItemView.as_view(), name='cart-add-item'),
    path('cart/items/<int:pk>/', views.CartItemDetailView.as_view(), name='cart-item-detail'),
    path('cart/clear/', views.CartClearView.as_view(), name='cart-clear'),
    path('orders/', views.OrderListView.as_view(), name='order-list'),
    path('orders/checkout/', views.OrderCheckoutView.as_view(), name='order-checkout'),
    path('orders/<int:pk>/', views.OrderDetailView.as_view(), name='order-detail'),
    path('orders/<int:pk>/cancel/', views.OrderCancelView.as_view(), name='order-cancel'),
]
