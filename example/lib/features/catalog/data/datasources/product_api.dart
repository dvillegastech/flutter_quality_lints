import '../../../../core/network/api_client.dart';
import '../models/product_dto.dart';

class ProductApi {
  const ProductApi(this._client);

  final ApiClient _client;

  Future<List<ProductDto>> fetchProducts() async {
    final json = await _client.getList('/products');
    return json.map(ProductDto.fromJson).toList();
  }
}
