import 'package:flutter/foundation.dart';

import '../../../catalog/domain/entities/product.dart';
import '../../domain/entities/cart.dart';

class CartController extends ChangeNotifier {
  Cart _cart = const Cart();

  Cart get cart => _cart;

  int get count => _cart.count;

  void add(Product product) {
    _cart = _cart.add(product);
    notifyListeners();
  }

  void remove(Product product) {
    _cart = _cart.remove(product);
    notifyListeners();
  }

  void clear() {
    _cart = const Cart();
    notifyListeners();
  }
}
