import 'package:flutter_quality_lints/src/rules/avoid_hardcoded_secrets.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidHardcodedSecretsTest);
  });
}

@reflectiveTest
class AvoidHardcodedSecretsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidHardcodedSecrets();
    super.setUp();
  }

  Future<void> test_reportsSecretNamedVariable() async {
    await expectLints(r'''
const apiKey = [!'a8f3k2m9x7q4w1z6'!];
''');
  }

  Future<void> test_reportsSecretNamedArgument() async {
    await expectLints(r'''
void login({required String password}) {}

void f() {
  login(password: [!'hunter2hunter2'!]);
}
''');
  }

  Future<void> test_reportsSecretNamedMapEntry() async {
    await expectLints(r'''
final headers = {'api-key': [!'a8f3k2m9x7q4w1z6'!]};
''');
  }

  Future<void> test_reportsSecretAssignedToField() async {
    await expectLints(r'''
class Config {
  String clientSecret = '';
}

void f(Config config) {
  config.clientSecret = [!'a8f3k2m9x7q4w1z6'!];
}
''');
  }

  Future<void> test_reportsAwsAccessKey() async {
    await expectLints(
      r'''const id = [!'AKIA'''
      r'''IOSFODNN7EXAMPLE'!];
''',
    );
  }

  Future<void> test_reportsStripeKey() async {
    await expectLints(
      r'''const key = [!'sk_'''
      r'''live_'''
      r'''4eC39HqLyjWDarjtT1zdp7dc'!];
''',
    );
  }

  Future<void> test_reportsGithubToken() async {
    await expectLints(
      r'''const value = [!'ghp'''
      r'''_abcdefghijklmnopqrstuvwxyzABCDEFGHIJ'!];
''',
    );
  }

  Future<void> test_reportsPrivateKey() async {
    await expectLints(
      r'''const pem = [!'-----BEGIN RSA '''
      r'''PRIVATE KEY-----'!];
''',
    );
  }

  Future<void> test_reportsJwt() async {
    await expectLints(
      r'''const value = [!'eyJhbGciOiJIUzI1NiJ9'''
      r'''.eyJzdWIiOiIxMjM0NTY3ODkwIn0'''
      r'''.dBjftJeZ4CVPmB92K27uhbUJU1p1r'!];
''',
    );
  }

  Future<void> test_allowsStorageKeysAndLabels() async {
    await expectNoLints(r'''
const tokenKey = 'auth_token';
const passwordHint = 'Enter your password';
const secretQuestion = 'What was your first pet called?';
''');
  }

  Future<void> test_allowsEnvironmentLookups() async {
    await expectNoLints(r'''
const apiKey = String.fromEnvironment('API_KEY');
''');
  }

  Future<void> test_allowsPlaceholders() async {
    await expectNoLints(r'''
const apiKey = 'YOUR_API_KEY_123';
const token = '<token-from-step-2>';
''');
  }

  Future<void> test_allowsOrdinaryStrings() async {
    await expectNoLints(r'''
const title = 'Welcome back in 2024';
const tokenEndpoint = 'https://auth.example.com/oauth2/token';
''');
  }
}
