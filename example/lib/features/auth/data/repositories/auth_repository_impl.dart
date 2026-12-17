// Playground: enforce_layer_dependencies (the data layer imports the
// presentation layer).
import '../../../../core/network/api_client.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/sign_in.dart';
import '../../presentation/pages/login_page.dart';
import '../datasources/auth_api.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._api);

  final AuthApi _api;

  @override
  Future<User> signIn({required String email, required String password}) async {
    try {
      final json = await _api.login(email, password);
      return User(id: json['id']! as String, name: json['name']! as String);
    } on ApiException catch (error) {
      throw SignInException('${error.message} (${LoginPage.routeName})');
    }
  }
}
