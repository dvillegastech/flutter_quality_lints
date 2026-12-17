import 'dart:async';

import 'package:flutter/material.dart';

import '../../../auth/domain/entities/user.dart';
import '../../../cart/domain/services/checkout_service.dart';
import '../../../cart/presentation/controllers/cart_controller.dart';
import '../../../cart/presentation/pages/cart_page.dart';
import '../../domain/entities/product.dart';
import '../../domain/usecases/get_products.dart';
import '../widgets/product_card.dart';
import 'product_detail_page.dart';

/// Playground: avoid_inline_future_in_builder, avoid_global_key_in_build,
/// avoid_widget_helper_methods,
/// prefer_media_query_aspect_methods, prefer_slivers_over_columns,
/// avoid_shrink_wrap_in_lists.
class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    required this.user,
    required this.getProducts,
    required this.cart,
    required this.checkout,
  });

  final User user;
  final GetProducts getProducts;
  final CartController cart;
  final CheckoutService checkout;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  String _query = '';
  Timer? _debounce;

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      setState(() => _query = value.toLowerCase());
    });
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Widget _buildHeader(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Hello, ${widget.user.name}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scaffoldKey = GlobalKey<ScaffoldState>();
    return Scaffold(
      key: scaffoldKey,
      appBar: AppBar(
        title: const Text('Catalog'),
        actions: [
          ListenableBuilder(
            listenable: widget.cart,
            builder: (context, _) => Badge(
              label: Text('${widget.cart.count}'),
              child: IconButton(
                icon: const Icon(Icons.shopping_cart),
                tooltip: 'Open the cart',
                onPressed: () => _open(
                  CartPage(cart: widget.cart, checkout: widget.checkout),
                ),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Product>>(
        future: widget.getProducts(),
        builder: (context, snapshot) {
          final products = snapshot.data;
          if (products == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final visible = products.where(
            (product) => product.name.toLowerCase().contains(_query),
          );
          return SingleChildScrollView(
            child: Column(
              children: [
                _buildHeader(context),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: _onQueryChanged,
                    decoration: const InputDecoration(
                      labelText: 'Search',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                for (final product in visible)
                  ProductCard(
                    product: product,
                    onAdd: () => widget.cart.add(product),
                    onOpen: () => _open(ProductDetailPage(product: product)),
                  ),
                ListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: const [
                    ListTile(
                      leading: Icon(Icons.local_shipping),
                      title: Text('Free shipping from 75 €'),
                    ),
                    ListTile(
                      leading: Icon(Icons.replay),
                      title: Text('30 day returns'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
