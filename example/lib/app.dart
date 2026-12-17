import 'package:flutter/material.dart';

import 'features/auth/domain/entities/user.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/catalog/presentation/pages/catalog_page.dart';
import 'injection.dart';

class ShopApp extends StatefulWidget {
  const ShopApp({super.key, required this.dependencies});

  final Dependencies dependencies;

  @override
  State<ShopApp> createState() => _ShopAppState();
}

class _ShopAppState extends State<ShopApp> {
  User? _user;

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    final user = _user;
    return MaterialApp(
      title: 'Quality Playground',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: user == null
          ? LoginPage(
              signIn: dependencies.signIn,
              onSignedIn: (user) => setState(() => _user = user),
            )
          : CatalogPage(
              user: user,
              getProducts: dependencies.getProducts,
              cart: dependencies.cart,
              checkout: dependencies.checkout,
            ),
    );
  }
}
