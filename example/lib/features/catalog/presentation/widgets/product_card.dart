import 'package:flutter/material.dart';

import '../../../../core/ui/placeholder_image.dart';
import '../../domain/entities/product.dart';

/// Playground: prefer_single_widget_per_file, require_image_semantic_label.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onAdd,
    required this.onOpen,
  });

  final Product product;
  final VoidCallback onAdd;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onOpen,
        leading: ColoredBox(
          color: product.color,
          child: Image.memory(placeholderImage, width: 48, height: 48),
        ),
        title: Text(product.name),
        subtitle: PriceTag(cents: product.priceCents),
        trailing: IconButton(
          icon: const Icon(Icons.add_shopping_cart),
          tooltip: 'Add ${product.name} to the cart',
          onPressed: product.isAvailable ? onAdd : null,
        ),
      ),
    );
  }
}

class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.cents});

  final int cents;

  @override
  Widget build(BuildContext context) {
    return Text(
      formatCents(cents),
      style: Theme.of(context).textTheme.labelLarge,
    );
  }
}
