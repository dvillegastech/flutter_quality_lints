// Playground: avoid_flutter_imports_in_domain (a UI type in an entity).
import 'package:flutter/material.dart';

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.priceCents,
    required this.stock,
    required this.color,
  });

  final String id;
  final String name;
  final int priceCents;
  final int stock;
  final Color color;

  bool get isAvailable => stock > 0;
}
