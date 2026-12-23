import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/delivery_zone.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/order_provider.dart';
import '../providers/store_provider.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  DeliveryZone? _selectedZone;
  String _paymentMethod = 'CASH_ON_DELIVERY';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    final store = context.read<StoreProvider>();
    _nameController.text = auth.user?.displayName ?? '';
    _selectedZone = store.selectedZone ??
        (store.zones.isNotEmpty ? store.zones.first : null);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedZone == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a delivery zone.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final order = await context.read<CartProvider>().checkout(
            deliveryZoneId: _selectedZone!.id,
            recipientName: _nameController.text,
            phoneNumber: _phoneController.text,
            deliveryCity: _cityController.text,
            deliveryAddress: _addressController.text,
            paymentMethod: _paymentMethod,
            notes: _notesController.text,
          );

      if (!mounted) return;
      await Future.wait([
        context.read<OrderProvider>().loadOrders(),
        context.read<StoreProvider>().fetchProducts(),
        context.read<AuthProvider>().refreshProfile(silent: false),
      ]);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order ${order.orderNumber} placed successfully!'),
        ),
      );
      Navigator.of(context).pop(true);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<StoreProvider>();
    final cart = context.watch<CartProvider>();
    final fee = _selectedZone?.deliveryFee ?? 0.0;
    final total = cart.subtotal + fee;

    return Scaffold(
      appBar: AppBar(title: const Text('Nationwide Checkout')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _selectedZone?.id,
              decoration: const InputDecoration(
                labelText: 'Delivery Zone',
                prefixIcon: Icon(Icons.map_outlined),
              ),
              dropdownColor: const Color(0xFF1A1A24),
              items: store.zones
                  .map(
                    (zone) => DropdownMenuItem<int>(
                      value: zone.id,
                      child: Text(
                        '${zone.name} — \$${zone.deliveryFee.toStringAsFixed(2)} (${zone.estimatedDays})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (zoneId) {
                final match = store.zones.where((z) => z.id == zoneId);
                if (match.isNotEmpty) {
                  setState(() => _selectedZone = match.first);
                }
              },
              validator: (val) =>
                  val == null ? 'Select a delivery zone.' : null,
            ),
            if (_selectedZone != null) ...[
              const SizedBox(height: 8),
              Text(
                'Cities covered: ${_selectedZone!.citiesCovered}',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Recipient Name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cityController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'City / Town',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Street Address / Landmark',
                prefixIcon: Icon(Icons.home_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required.' : null,
            ),
            const SizedBox(height: 16),
            Text(
              'Payment Method',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Cash on Delivery'),
                  selected: _paymentMethod == 'CASH_ON_DELIVERY',
                  onSelected: (_) =>
                      setState(() => _paymentMethod = 'CASH_ON_DELIVERY'),
                ),
                ChoiceChip(
                  label: const Text('Mobile Money'),
                  selected: _paymentMethod == 'MOBILE_MONEY',
                  onSelected: (_) =>
                      setState(() => _paymentMethod = 'MOBILE_MONEY'),
                ),
                ChoiceChip(
                  label: const Text('Card'),
                  selected: _paymentMethod == 'CARD',
                  onSelected: (_) => setState(() => _paymentMethod = 'CARD'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Delivery Notes (optional)',
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Items (${cart.itemCount})'),
                        Text('\$${cart.subtotal.toStringAsFixed(2)}'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Nationwide Shipping'),
                        Text('\$${fee.toStringAsFixed(2)}'),
                      ],
                    ),
                    const Divider(height: 20, color: Colors.white12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Due',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '\$${total.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _submitting ? null : _placeOrder,
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : Text('Place Order • \$${total.toStringAsFixed(2)}'),
            ),
          ],
        ),
      ),
    );
  }
}
