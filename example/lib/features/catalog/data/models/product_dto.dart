import 'package:flutter/material.dart';

import '../../domain/entities/product.dart';

class ProductDto {
  const ProductDto({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
  });

  factory ProductDto.fromJson(Map<String, Object?> json) => ProductDto(
    id: json['id']! as String,
    name: json['name']! as String,
    price: json['price']! as int,
    stock: json['stock']! as int,
  );

  final String id;
  final String name;
  final int price;
  final int stock;

  Product toEntity() => Product(
    id: id,
    name: name,
    priceCents: price,
    stock: stock,
    color: Colors.primaries[id.hashCode % Colors.primaries.length],
  );
}
