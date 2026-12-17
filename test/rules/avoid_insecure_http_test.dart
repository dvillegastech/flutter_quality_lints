import 'package:flutter_quality_lints/src/rules/avoid_insecure_http.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidInsecureHttpTest);
  });
}

@reflectiveTest
class AvoidInsecureHttpTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidInsecureHttp();
    super.setUp();
  }

  Future<void> test_reportsHttpUrl() async {
    await expectLints(r'''
const baseUrl = [!'http://api.example.com/v1/users'!];
''');
  }

  Future<void> test_reportsInterpolatedUrl() async {
    await expectLints(r'''
String f(String id) => [!'http://api.example.com/users/$id'!];
''');
  }

  Future<void> test_allowsHttps() async {
    await expectNoLints(r'''
const baseUrl = 'https://api.example.com/v1/users';
''');
  }

  Future<void> test_allowsLocalHosts() async {
    await expectNoLints(r'''
const a = 'http://localhost:8080/api';
const b = 'http://127.0.0.1:3000';
const c = 'http://10.0.2.2:8080';
const d = 'http://192.168.1.20/status';
const e = 'http://printer.local/jobs';
''');
  }

  Future<void> test_allowsNamespacesAndPrefixes() async {
    await expectNoLints(r'''
const svg = 'http://www.w3.org/2000/svg';
const android = 'http://schemas.android.com/apk/res/android';
bool f(String url) => url.startsWith('http://');
''');
  }
}
