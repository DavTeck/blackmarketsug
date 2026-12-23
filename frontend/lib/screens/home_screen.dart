import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/store_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/zone_selector_sheet.dart';
import 'auth_screen.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openZonePicker() async {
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

  Future<void> _handleQuickAdd(Product product) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      final loggedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
      if (loggedIn != true || !mounted) return;
      await context.read<CartProvider>().loadCart();
      if (!mounted) return;
    }

    try {
      await context.read<CartProvider>().addToCart(productId: product.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added "${product.title}" to cart.'),
          duration: const Duration(seconds: 2),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<StoreProvider>();
    final zone = store.selectedZone;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Text(
                'B',
                style: TextStyle(
                  color: Color(0xFF0B0B0F),
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'BLACKMARKET',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              onPressed: _openZonePicker,
              avatar: Icon(
                Icons.location_on_rounded,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              label: Text(
                zone?.code ?? 'Zone',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              side: BorderSide(
                color: theme.colorScheme.primary.withValues(alpha: 0.45),
              ),
              backgroundColor: const Color(0xFF1A1A24),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: store.bootstrap,
        color: theme.colorScheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search bar
                    TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: store.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'Search streetwear, tech, footwear...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  store.setSearchQuery('');
                                  setState(() {});
                                },
                              )
                            : IconButton(
                                icon: const Icon(Icons.arrow_forward_rounded),
                                onPressed: () =>
                                    store.setSearchQuery(_searchController.text),
                              ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 14),

                    // Error banner if Django is unreachable
                    if (store.error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.redAccent.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.cloud_off_rounded,
                              color: Colors.redAccent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                store.error!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: store.bootstrap,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Nationwide Express Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF282012),
                            Color(0xFF191926),
                            Color(0xFF111816),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: theme.colorScheme.primary
                              .withValues(alpha: 0.32),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.secondary
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'NATIONWIDE EXPRESS',
                                    style: TextStyle(
                                      color: theme.colorScheme.secondary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Shop & Sell\nAcross Every Region',
                                  style: TextStyle(
                                    fontSize: 20,
                                    height: 1.18,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  zone == null
                                      ? 'Fast tracked shipping to all 6 delivery zones.'
                                      : 'To ${zone.name}: \$${zone.deliveryFee.toStringAsFixed(2)} • ${zone.estimatedDays}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.18),
                              border: Border.all(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Icon(
                              Icons.local_shipping_rounded,
                              size: 30,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Category chips
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: const Text('All'),
                              selected: store.selectedCategorySlug == null,
                              onSelected: (_) => store.selectCategory(null),
                            ),
                          ),
                          ...store.categories.map(
                            (cat) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(cat.name),
                                selected:
                                    store.selectedCategorySlug == cat.slug,
                                onSelected: (_) => store.selectCategory(
                                  store.selectedCategorySlug == cat.slug
                                      ? null
                                      : cat.slug,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Sort + Featured row
                    Row(
                      children: [
                        FilterChip(
                          label: const Text('Featured'),
                          selected: store.featuredOnly,
                          onSelected: store.setFeaturedOnly,
                          avatar: const Icon(Icons.auto_awesome_rounded,
                              size: 16),
                        ),
                        const Spacer(),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: store.sortBy,
                            dropdownColor: const Color(0xFF1A1A24),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'newest',
                                child: Text('Newest'),
                              ),
                              DropdownMenuItem(
                                value: 'price_asc',
                                child: Text('Price: Low → High'),
                              ),
                              DropdownMenuItem(
                                value: 'price_desc',
                                child: Text('Price: High → Low'),
                              ),
                              DropdownMenuItem(
                                value: 'rating',
                                child: Text('Top Rated'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) store.setSortBy(value);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),

            if (store.loading && store.products.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (store.products.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 48,
                          color: Colors.white38,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No matching listings found.',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Try clearing filters or pull down to refresh from Django.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white54),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            store.setFeaturedOnly(false);
                            store.setSearchQuery('');
                            store.selectCategory(null);
                          },
                          child: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.68,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = store.products[index];
                      return ProductCard(
                        product: product,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProductDetailScreen(product: product),
                            ),
                          );
                        },
                        onAddToCart: () => _handleQuickAdd(product),
                      );
                    },
                    childCount: store.products.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
