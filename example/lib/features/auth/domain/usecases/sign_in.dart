// Playground: enforce_layer_dependencies (the domain layer imports the data
// layer).
import '../../data/datasources/auth_api.dart';
import '../entities/user.dart';
import '../repositories/auth_repository.dart';

class SignInException implements Exception {
  const SignInException(this.message);

  final String message;
}

class SignIn {
  const SignIn(this._repository);

  final AuthRepository _repository;

  Future<User> call({required String email, required String password}) {
    if (!email.contains('@')) {
      throw const SignInException('Enter a valid email');
    }
    if (password.length < AuthApi.minPasswordLength) {
      throw const SignInException('The password is too short');
    }
    return _repository.signIn(email: email.trim(), password: password);
  }
}
