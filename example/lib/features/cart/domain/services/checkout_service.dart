import '../entities/cart.dart';

/// Playground: avoid_long_methods (the limit is lowered to 40 lines in
/// analysis_options.yaml), avoid_nested_conditionals, avoid_magic_numbers,
/// prefer_early_return.
class CheckoutService {
  const CheckoutService();

  OrderSummary summarize(Cart cart, {String? coupon, bool express = false}) {
    var subtotal = 0;
    for (final item in cart.items) {
      subtotal += item.product.priceCents * item.quantity;
    }

    var discount = 0;
    if (coupon != null) {
      if (coupon.isNotEmpty) {
        if (coupon == 'WELCOME') {
          if (subtotal > 5000) {
            discount = subtotal * 15 ~/ 100;
          } else {
            discount = subtotal * 5 ~/ 100;
          }
        }
      }
    }

    var shipping = 499;
    if (express) {
      shipping = shipping + 700;
    }
    if (subtotal - discount >= 7500) {
      shipping = 0;
    }
    if (coupon == 'FREESHIP') {
      shipping = 0;
    }
    if (cart.items.isEmpty) {
      shipping = 0;
    }

    final taxable = subtotal - discount;
    final tax = (taxable * 0.21).round();

    final lines = <String>[];
    lines.add('Subtotal: ${_format(subtotal)}');
    if (discount > 0) {
      lines.add('Discount ($coupon): -${_format(discount)}');
    }
    if (shipping == 0) {
      lines.add('Shipping: free');
    } else {
      lines.add('Shipping: ${_format(shipping)}');
    }
    lines.add('VAT: ${_format(tax)}');

    return OrderSummary(
      subtotal: subtotal,
      discount: discount,
      shipping: shipping,
      tax: tax,
      lines: lines,
    );
  }

  /// Throws a [StateError] when the cart can't be paid for.
  void validate(Cart cart) {
    if (cart.items.isNotEmpty) {
      for (final item in cart.items) {
        if (item.quantity > item.product.stock) {
          throw StateError('Not enough stock of ${item.product.name}');
        }
      }
      final summary = summarize(cart);
      if (summary.total <= 0) {
        throw StateError('Nothing to pay');
      }
    }
  }

  String _format(int cents) =>
      '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')} €';
}
