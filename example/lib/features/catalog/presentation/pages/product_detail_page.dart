import 'package:flutter/material.dart';

import '../../domain/entities/product.dart';
import '../widgets/product_card.dart';

/// Playground: prefer_stateless_widgets.
class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.product});

  final Product product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return Scaffold(
      appBar: AppBar(title: Text(product.name)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PriceTag(cents: product.priceCents),
            const SizedBox(height: 8),
            Text(
              product.isAvailable
                  ? '${product.stock} in stock'
                  : 'Out of stock',
            ),
          ],
        ),
      ),
    );
  }
}
