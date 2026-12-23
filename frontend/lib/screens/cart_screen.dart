import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/store_provider.dart';
import '../widgets/product_visual.dart';
import 'auth_screen.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  final VoidCallback? onOrderPlaced;

  const CartScreen({super.key, this.onOrderPlaced});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final cartProvider = context.watch<CartProvider>();
    final zone = context.watch<StoreProvider>().selectedZone;

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Your Cart')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 64,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Sign in to view your cart',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your cart syncs directly with the Django backend so items stay saved.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    final ok = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => const AuthScreen()),
                    );
                    if (ok == true && context.mounted) {
                      await context.read<CartProvider>().loadCart();
                    }
                  },
                  child: const Text('Sign In / Register'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final estimatedDelivery = zone?.deliveryFee ?? 0.0;
    final estimatedTotal = cartProvider.subtotal + estimatedDelivery;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Cart'),
        actions: [
          if (!cartProvider.isEmpty)
            TextButton(
              onPressed: () async {
                try {
                  await context.read<CartProvider>().clearCart();
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              },
              child: const Text('Clear'),
            ),
        ],
      ),
      body: cartProvider.loading && cartProvider.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : cartProvider.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.remove_shopping_cart_outlined,
                          size: 56,
                          color: Colors.white38,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Your cart is empty',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Browse nationwide listings and tap the cart button to add items.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: cartProvider.loadCart,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: cartProvider.cart.items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = cartProvider.cart.items[index];
                            return Card(
                              margin: EdgeInsets.zero,
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 78,
                                      height: 78,
                                      child: ProductVisual(
                                        imageUrl: item.product.imageUrl,
                                        accentHex: item.product.accentHex,
                                        categoryIconName:
                                            item.product.category.iconName,
                                        iconSize: 28,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.product.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '\$${item.product.price.toStringAsFixed(2)} each',
                                            style: const TextStyle(
                                              color: Colors.white60,
                                              fontSize: 12,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              _QtyButton(
                                                icon: Icons.remove_rounded,
                                                onPressed: () async {
                                                  try {
                                                    await context
                                                        .read<CartProvider>()
                                                        .updateQuantity(
                                                          cartItemId: item.id,
                                                          quantity:
                                                              item.quantity - 1,
                                                        );
                                                  } catch (e) {
                                                    if (!context.mounted) {
                                                      return;
                                                    }
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content:
                                                            Text(e.toString()),
                                                      ),
                                                    );
                                                  }
                                                },
                                              ),
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                ),
                                                child: Text(
                                                  '${item.quantity}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              _QtyButton(
                                                icon: Icons.add_rounded,
                                                onPressed: () async {
                                                  try {
                                                    await context
                                                        .read<CartProvider>()
                                                        .updateQuantity(
                                                          cartItemId: item.id,
                                                          quantity:
                                                              item.quantity + 1,
                                                        );
                                                  } catch (e) {
                                                    if (!context.mounted) {
                                                      return;
                                                    }
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content:
                                                            Text(e.toString()),
                                                      ),
                                                    );
                                                  }
                                                },
                                              ),
                                              const Spacer(),
                                              Text(
                                                '\$${item.lineTotal.toStringAsFixed(2)}',
                                                style: TextStyle(
                                                  color:
                                                      theme.colorScheme.primary,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Remove item',
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Colors.white54,
                                      ),
                                      onPressed: () async {
                                        try {
                                          await context
                                              .read<CartProvider>()
                                              .removeItem(item.id);
                                        } catch (e) {
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(e.toString()),
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      decoration: const BoxDecoration(
                        color: Color(0xFF14141C),
                        border: Border(top: BorderSide(color: Colors.white10)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            _SummaryRow(
                              label: 'Subtotal (${cartProvider.itemCount} items)',
                              value:
                                  '\$${cartProvider.subtotal.toStringAsFixed(2)}',
                            ),
                            const SizedBox(height: 6),
                            _SummaryRow(
                              label: zone == null
                                  ? 'Delivery (select zone at checkout)'
                                  : 'Delivery (${zone.name})',
                              value:
                                  '\$${estimatedDelivery.toStringAsFixed(2)}',
                            ),
                            const Divider(height: 20, color: Colors.white12),
                            _SummaryRow(
                              label: 'Estimated Total',
                              value: '\$${estimatedTotal.toStringAsFixed(2)}',
                              bold: true,
                              valueColor: theme.colorScheme.primary,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () async {
                                  final placed =
                                      await Navigator.of(context).push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) => const CheckoutScreen(),
                                    ),
                                  );
                                  if (placed == true && onOrderPlaced != null) {
                                    onOrderPlaced!();
                                  }
                                },
                                child: const Text('Proceed to Checkout'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _QtyButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xFF242433),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? Colors.white : Colors.white70,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            fontSize: bold ? 18 : 14,
          ),
        ),
      ],
    );
  }
}
