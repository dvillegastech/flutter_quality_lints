import '../logging/app_logger.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => 'ApiException: $message';
}

/// A stand-in for an HTTP client: it answers from memory after a short delay,
/// so the app runs without a backend.
///
/// Playground: avoid_logging_sensitive_data.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.apiKey,
    this.latency = const Duration(milliseconds: 400),
    AppLogger logger = const AppLogger(),
  }) : _logger = logger;

  final String baseUrl;
  final String apiKey;
  final Duration latency;
  final AppLogger _logger;

  Future<Map<String, Object?>> post(
    String path,
    Map<String, Object?> body,
  ) async {
    final password = body['password'];
    _logger.d('POST $baseUrl$path password=$password key=$apiKey');
    await Future<void>.delayed(latency);

    if (path != '/login') throw ApiException('Unknown endpoint $path');
    if (password != 'flutter') {
      throw const ApiException('Wrong email or password');
    }
    final email = body['email']! as String;
    return {'id': 'u-1', 'name': email.split('@').first};
  }

  Future<List<Map<String, Object?>>> getList(String path) async {
    _logger.d('GET $baseUrl$path');
    await Future<void>.delayed(latency);

    if (path != '/products') throw ApiException('Unknown endpoint $path');
    return const [
      {'id': 'p-1', 'name': 'Mechanical keyboard', 'price': 8900, 'stock': 4},
      {'id': 'p-2', 'name': 'Wireless mouse', 'price': 3450, 'stock': 12},
      {'id': 'p-3', 'name': 'USB-C dock', 'price': 12900, 'stock': 0},
      {'id': 'p-4', 'name': 'Laptop stand', 'price': 4200, 'stock': 7},
      {'id': 'p-5', 'name': 'Webcam', 'price': 5990, 'stock': 3},
    ];
  }
}
