import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_api.dart';

class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl(this._api);

  final ProductApi _api;

  @override
  Future<List<Product>> getProducts() async {
    final dtos = await _api.fetchProducts();
    return [for (final dto in dtos) dto.toEntity()];
  }
}
