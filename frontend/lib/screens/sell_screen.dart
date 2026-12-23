import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/store_provider.dart';
import '../widgets/product_visual.dart';
import 'auth_screen.dart';

class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _originalPriceController = TextEditingController();
  final _stockController = TextEditingController(text: '5');
  final _imageUrlController = TextEditingController();

  int? _categoryId;
  int? _originZoneId;
  bool _shipsNationwide = true;
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _originalPriceController.dispose();
    _stockController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;
    final store = context.read<StoreProvider>();
    final categoryId = _categoryId ??
        (store.categories.isNotEmpty ? store.categories.first.id : null);
    if (categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Categories have not loaded from Django yet.'),
        ),
      );
      return;
    }

    final price = double.parse(_priceController.text.trim());
    final originalRaw = _originalPriceController.text.trim();
    final originalPrice =
        originalRaw.isEmpty ? null : double.tryParse(originalRaw);
    final stock = int.parse(_stockController.text.trim());

    setState(() => _submitting = true);
    try {
      final created = await store.createProduct(
        title: _titleController.text,
        description: _descriptionController.text,
        price: price,
        originalPrice: originalPrice,
        stock: stock,
        categoryId: categoryId,
        originZoneId: _originZoneId ?? store.selectedZone?.id,
        imageUrl: _imageUrlController.text,
        shipsNationwide: _shipsNationwide,
      );

      if (!mounted) return;
      _titleController.clear();
      _descriptionController.clear();
      _priceController.clear();
      _originalPriceController.clear();
      _stockController.text = '5';
      _imageUrlController.clear();

      await context.read<AuthProvider>().refreshProfile(silent: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Published "${created.title}" nationwide!'),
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deleteListing(int productId, String title) async {
    try {
      await context.read<StoreProvider>().deleteProduct(productId);
      if (!mounted) return;
      await context.read<AuthProvider>().refreshProfile(silent: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Removed "$title".')),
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
    final auth = context.watch<AuthProvider>();
    final store = context.watch<StoreProvider>();

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sell Nationwide')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.storefront_rounded,
                  size: 64,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Sell across every region',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Sign in to publish products to the BLACKMARKET nationwide catalog and manage inventory.',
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
                      await context.read<StoreProvider>().loadMyListings();
                    }
                  },
                  child: const Text('Sign In to Sell'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final effectiveCategoryId = _categoryId ??
        (store.categories.isNotEmpty ? store.categories.first.id : null);
    final effectiveZoneId = _originZoneId ??
        store.selectedZone?.id ??
        (store.zones.isNotEmpty ? store.zones.first.id : null);

    return Scaffold(
      appBar: AppBar(title: const Text('Sell Nationwide')),
      body: RefreshIndicator(
        onRefresh: () async {
          await store.bootstrap();
          await store.loadMyListings();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Create New Listing',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _titleController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Product Title',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required.' : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: effectiveCategoryId,
                        decoration: const InputDecoration(labelText: 'Category'),
                        dropdownColor: const Color(0xFF1A1A24),
                        items: store.categories
                            .map(
                              (c) => DropdownMenuItem<int>(
                                value: c.id,
                                child: Text(c.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _categoryId = v),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: effectiveZoneId,
                        decoration: const InputDecoration(
                          labelText: 'Origin Hub / Zone',
                        ),
                        dropdownColor: const Color(0xFF1A1A24),
                        items: store.zones
                            .map(
                              (z) => DropdownMenuItem<int>(
                                value: z.id,
                                child: Text('${z.name} (${z.code})'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _originZoneId = v),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Price (\$)',
                              ),
                              validator: (v) {
                                final parsed =
                                    double.tryParse((v ?? '').trim());
                                if (parsed == null || parsed <= 0) {
                                  return 'Enter > 0';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _originalPriceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Was Price (opt)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Stock Quantity',
                        ),
                        validator: (v) {
                          final parsed = int.tryParse((v ?? '').trim());
                          if (parsed == null || parsed < 1) {
                            return 'Enter at least 1.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required.' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _imageUrlController,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Image URL (optional)',
                          hintText: 'https://...',
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Ships Nationwide'),
                        subtitle: const Text(
                          'Available for delivery to all 6 regions',
                          style: TextStyle(fontSize: 12, color: Colors.white60),
                        ),
                        value: _shipsNationwide,
                        onChanged: (v) => setState(() => _shipsNationwide = v),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _submitting ? null : _publish,
                        icon: _submitting
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.publish_rounded),
                        label: const Text('Publish Listing'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'My Active Listings (${store.myListings.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            if (store.loadingMyListings)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (store.myListings.isEmpty)
              const Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'You have not published any listings yet. Use the form above to start selling nationwide.',
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
              )
            else
              ...store.myListings.map(
                (product) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: SizedBox(
                        width: 52,
                        height: 52,
                        child: ProductVisual(
                          imageUrl: product.imageUrl,
                          accentHex: product.accentHex,
                          categoryIconName: product.category.iconName,
                          iconSize: 22,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      title: Text(
                        product.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '\$${product.price.toStringAsFixed(2)} • Stock: ${product.stock}',
                        style: const TextStyle(color: Colors.white60),
                      ),
                      trailing: IconButton(
                        tooltip: 'Remove listing',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.redAccent,
                        ),
                        onPressed: () =>
                            _deleteListing(product.id, product.title),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
