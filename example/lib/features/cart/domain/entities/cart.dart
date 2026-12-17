import '../../../catalog/domain/entities/product.dart';

class CartItem {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;
}

class Cart {
  const Cart([this.items = const []]);

  final List<CartItem> items;

  int get count => items.fold(0, (total, item) => total + item.quantity);

  Cart add(Product product) {
    final exists = items.any((item) => item.product.id == product.id);
    return Cart([
      for (final item in items)
        if (item.product.id == product.id)
          CartItem(product: product, quantity: item.quantity + 1)
        else
          item,
      if (!exists) CartItem(product: product, quantity: 1),
    ]);
  }

  Cart remove(Product product) => Cart([
    for (final item in items)
      if (item.product.id != product.id) item,
  ]);
}

class OrderSummary {
  const OrderSummary({
    required this.subtotal,
    required this.discount,
    required this.shipping,
    required this.tax,
    required this.lines,
  });

  final int subtotal;
  final int discount;
  final int shipping;
  final int tax;

  /// The summary as text, one line per concept.
  final List<String> lines;

  int get total => subtotal - discount + shipping + tax;
}
