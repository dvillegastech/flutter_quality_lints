import '../../../../core/network/api_client.dart';

class AuthApi {
  const AuthApi(this._client);

  static const minPasswordLength = 4;

  final ApiClient _client;

  Future<Map<String, Object?>> login(String email, String password) =>
      _client.post('/login', {'email': email, 'password': password});
}
