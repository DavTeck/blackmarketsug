import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/store_provider.dart';
import '../widgets/product_visual.dart';
import '../widgets/zone_selector_sheet.dart';
import 'auth_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  bool _adding = false;

  Future<void> _addToCart() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      final loggedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
      if (loggedIn != true || !mounted) return;
      await context.read<CartProvider>().loadCart();
      if (!mounted) return;
    }

    setState(() => _adding = true);
    try {
      await context.read<CartProvider>().addToCart(
            productId: widget.product.id,
            quantity: _quantity,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Added $_quantity × "${widget.product.title}" to cart.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _changeZone() async {
    final store = context.read<StoreProvider>();
    final chosen = await showZoneSelectorSheet(
      context: context,
      zones: store.zones,
      selectedZone: store.selectedZone,
    );
    if (chosen != null) {
      await store.selectZone(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = widget.product;
    final zone = context.watch<StoreProvider>().selectedZone;

    return Scaffold(
      appBar: AppBar(
        title: Text(product.category.name),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.15,
              child: ProductVisual(
                imageUrl: product.imageUrl,
                accentHex: product.accentHex,
                categoryIconName: product.category.iconName,
                label: product.category.name,
                iconSize: 64,
                borderRadius: BorderRadius.circular(22),
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(Icons.storefront_rounded, size: 16),
                  label: Text('Seller: ${product.sellerUsername}'),
                ),
                if (product.originZone != null)
                  Chip(
                    avatar: const Icon(Icons.hub_outlined, size: 16),
                    label: Text('Ships from ${product.originZone!.name}'),
                  ),
                Chip(
                  avatar: Icon(
                    product.inStock
                        ? Icons.check_circle_outline_rounded
                        : Icons.cancel_outlined,
                    size: 16,
                    color: product.inStock
                        ? theme.colorScheme.secondary
                        : Colors.redAccent,
                  ),
                  label: Text(
                    product.inStock
                        ? '${product.stock} in stock'
                        : 'Out of stock',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              product.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${product.price.toStringAsFixed(2)}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (product.hasDiscount) ...[
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '\$${product.originalPrice!.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white38,
                        decoration: TextDecoration.lineThrough,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'SAVE ${product.discountPercent}%',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                const Icon(Icons.star_rounded, color: Color(0xFFF5A623)),
                const SizedBox(width: 4),
                Text(
                  product.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Nationwide delivery estimate card
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                onTap: _changeZone,
                leading: Icon(
                  Icons.local_shipping_rounded,
                  color: theme.colorScheme.secondary,
                ),
                title: Text(
                  zone == null
                      ? 'Nationwide Delivery Available'
                      : 'Deliver to ${zone.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  zone == null
                      ? 'Tap to select your region and see shipping cost.'
                      : 'Fee: \$${zone.deliveryFee.toStringAsFixed(2)} • Estimated: ${zone.estimatedDays}\n${zone.citiesCovered}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                trailing: const Text(
                  'Change',
                  style: TextStyle(
                    color: Color(0xFFF5A623),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Description',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              product.description,
              style: const TextStyle(
                color: Colors.white70,
                height: 1.5,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: Color(0xFF14141C),
            border: Border(top: BorderSide(color: Colors.white10)),
          ),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1F1F2B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Text(
                      '$_quantity',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      onPressed: _quantity < product.stock
                          ? () => setState(() => _quantity++)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: (!product.inStock || _adding) ? null : _addToCart,
                  icon: _adding
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_shopping_cart_rounded),
                  label: Text(
                    product.inStock
                        ? 'Add • \$${(product.price * _quantity).toStringAsFixed(2)}'
                        : 'Out of Stock',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
