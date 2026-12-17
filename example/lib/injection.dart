import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'features/auth/data/datasources/auth_api.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/sign_in.dart';
import 'features/cart/domain/services/checkout_service.dart';
import 'features/cart/presentation/controllers/cart_controller.dart';
import 'features/catalog/data/datasources/product_api.dart';
import 'features/catalog/data/repositories/product_repository_impl.dart';
import 'features/catalog/domain/usecases/get_products.dart';

/// The composition root: the only place that knows every layer.
class Dependencies {
  const Dependencies({
    required this.signIn,
    required this.getProducts,
    required this.cart,
    required this.checkout,
  });

  factory Dependencies.create() {
    final client = ApiClient(
      baseUrl: AppConfig.baseUrl,
      apiKey: AppConfig.apiKey,
    );
    return Dependencies(
      signIn: SignIn(AuthRepositoryImpl(AuthApi(client))),
      getProducts: GetProducts(ProductRepositoryImpl(ProductApi(client))),
      cart: CartController(),
      checkout: const CheckoutService(),
    );
  }

  final SignIn signIn;
  final GetProducts getProducts;
  final CartController cart;
  final CheckoutService checkout;
}
