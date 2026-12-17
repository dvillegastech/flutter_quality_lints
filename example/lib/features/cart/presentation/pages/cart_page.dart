import 'package:flutter/material.dart';

import '../../../../core/ui/placeholder_image.dart';
import '../../domain/services/checkout_service.dart';
import '../controllers/cart_controller.dart';

/// This page has no findings: use it to compare with the others.
class CartPage extends StatelessWidget {
  const CartPage({super.key, required this.cart, required this.checkout});

  final CartController cart;
  final CheckoutService checkout;

  void _pay(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    try {
      checkout.validate(cart.cart);
      cart.clear();
      messenger.showSnackBar(const SnackBar(content: Text('Order placed')));
    } on StateError catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: ListenableBuilder(
        listenable: cart,
        builder: (context, _) {
          final items = cart.cart.items;
          if (items.isEmpty) {
            return const Center(child: Text('Your cart is empty'));
          }
          final summary = checkout.summarize(cart.cart);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final item in items)
                ListTile(
                  title: Text(item.product.name),
                  subtitle: Text(
                    '${item.quantity} × '
                    '${formatCents(item.product.priceCents)}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Remove ${item.product.name}',
                    onPressed: () => cart.remove(item.product),
                  ),
                ),
              const Divider(),
              for (final line in summary.lines) Text(line),
              const SizedBox(height: 8),
              Text(
                'Total: ${formatCents(summary.total)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _pay(context),
                child: const Text('Pay'),
              ),
            ],
          );
        },
      ),
    );
  }
}
