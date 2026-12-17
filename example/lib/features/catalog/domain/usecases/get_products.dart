import '../entities/product.dart';
import '../repositories/product_repository.dart';

class GetProducts {
  const GetProducts(this._repository);

  final ProductRepository _repository;

  /// The catalog, with the products in stock first.
  Future<List<Product>> call() async {
    final products = await _repository.getProducts();
    return [
      ...products.where((product) => product.isAvailable),
      ...products.where((product) => !product.isAvailable),
    ];
  }
}
