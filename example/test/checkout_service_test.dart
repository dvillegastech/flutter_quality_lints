import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quality_playground/features/cart/domain/entities/cart.dart';
import 'package:quality_playground/features/cart/domain/services/checkout_service.dart';
import 'package:quality_playground/features/catalog/domain/entities/product.dart';

Product product({String id = 'p', int price = 1000, int stock = 5}) => Product(
  id: id,
  name: 'Product $id',
  priceCents: price,
  stock: stock,
  color: Colors.indigo,
);

void main() {
  const checkout = CheckoutService();

  group('summarize', () {
    test('an empty cart costs nothing', () {
      final summary = checkout.summarize(const Cart());
      expect(summary.total, 0);
      expect(summary.shipping, 0);
    });

    test('adds standard shipping and 21% VAT', () {
      final summary = checkout.summarize(const Cart().add(product()));
      expect(summary.subtotal, 1000);
      expect(summary.shipping, 499);
      expect(summary.tax, 210);
      expect(summary.total, 1709);
      expect(summary.lines, [
        'Subtotal: 10,00 €',
        'Shipping: 4,99 €',
        'VAT: 2,10 €',
      ]);
    });

    test('multiplies by the quantity', () {
      final item = product(price: 1250);
      final summary = checkout.summarize(const Cart().add(item).add(item));
      expect(summary.subtotal, 2500);
    });

    test('WELCOME gives 5% up to 50 € and 15% above', () {
      final small = checkout.summarize(
        const Cart().add(product(price: 5000)),
        coupon: 'WELCOME',
      );
      expect(small.discount, 250);

      final large = checkout.summarize(
        const Cart().add(product(price: 6000)),
        coupon: 'WELCOME',
      );
      expect(large.discount, 900);
      expect(large.lines, contains('Discount (WELCOME): -9,00 €'));
    });

    test('unknown and empty coupons give no discount', () {
      final cart = const Cart().add(product());
      expect(checkout.summarize(cart, coupon: 'NOPE').discount, 0);
      expect(checkout.summarize(cart, coupon: '').discount, 0);
    });

    test('shipping is free from 75 € after discounts', () {
      expect(
        checkout.summarize(const Cart().add(product(price: 7500))).shipping,
        0,
      );
      expect(
        checkout.summarize(const Cart().add(product(price: 7499))).shipping,
        499,
      );
      // 80 € - 15% = 68 €: below the threshold again.
      expect(
        checkout
            .summarize(
              const Cart().add(product(price: 8000)),
              coupon: 'WELCOME',
            )
            .shipping,
        499,
      );
    });

    test('express shipping costs 7 € more', () {
      final summary = checkout.summarize(
        const Cart().add(product()),
        express: true,
      );
      expect(summary.shipping, 1199);
    });

    test('FREESHIP removes the shipping cost', () {
      final summary = checkout.summarize(
        const Cart().add(product()),
        coupon: 'FREESHIP',
        express: true,
      );
      expect(summary.shipping, 0);
      expect(summary.lines, contains('Shipping: free'));
    });
  });

  group('validate', () {
    test('accepts a cart that is in stock', () {
      expect(
        () => checkout.validate(const Cart().add(product())),
        returnsNormally,
      );
    });

    test('accepts an empty cart', () {
      expect(() => checkout.validate(const Cart()), returnsNormally);
    });

    test('rejects more units than there are in stock', () {
      final scarce = product(stock: 1);
      expect(
        () => checkout.validate(const Cart().add(scarce).add(scarce)),
        throwsStateError,
      );
    });
  });
}
