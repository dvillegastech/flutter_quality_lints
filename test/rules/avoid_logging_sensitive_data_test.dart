import 'package:flutter_quality_lints/src/rules/avoid_logging_sensitive_data.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidLoggingSensitiveDataTest);
  });
}

@reflectiveTest
class AvoidLoggingSensitiveDataTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidLoggingSensitiveData();
    super.setUp();
  }

  Future<void> test_reportsInterpolatedPassword() async {
    await expectLints(r'''
void f(String email, String password) {
  print('login $email / $[!password!]');
}
''');
  }

  Future<void> test_reportsDebugPrintArgument() async {
    await expectLints(r'''
void debugPrint(String? message) {}

void f(String apiKey) {
  debugPrint([!apiKey!]);
}
''');
  }

  Future<void> test_reportsLoggerCalls() async {
    await expectLints(r'''
class Logger {
  void d(Object? message) {}
}

final logger = Logger();

void f(String accessToken) {
  logger.d('token: $[!accessToken!]');
}
''');
  }

  Future<void> test_reportsPropertiesOfObjects() async {
    await expectLints(r'''
class Session {
  String token = '';
}

void f(Session session) {
  print('session: ${session.[!token!]}');
}
''');
  }

  Future<void> test_allowsMetadataAboutSecrets() async {
    await expectNoLints(r'''
void f(int tokenCount, Object passwordController, bool passwordVisible) {
  print('tokens: $tokenCount $passwordController $passwordVisible');
}
''');
  }

  Future<void> test_allowsNonSensitiveData() async {
    await expectNoLints(r'''
class TokenService {
  String describe() => '';
}

void f(String email, TokenService tokenService) {
  print('user $email ${tokenService.describe()}');
}
''');
  }

  Future<void> test_ignoresCallsThatAreNotLogging() async {
    await expectNoLints(r'''
void save(String password) {}

void f(String password) {
  save(password);
}
''');
  }
}
