import 'package:flutter_quality_lints/src/rules/avoid_long_methods.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidLongMethodsTest);
  });
}

@reflectiveTest
class AvoidLongMethodsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidLongMethods();
    super.setUp();
  }

  Future<void> test_reportsLongFunction() async {
    await expectLints(
      '''void g() {}\n\nvoid [!f!]() {\n${'  g();\n' * 59}}\n''',
    );
  }

  Future<void> test_reportsLongMethod() async {
    await expectLints(
      '''void g() {}\n\nclass A {\n  void [!run!]() {\n${'    g();\n' * 59}  }\n}\n''',
    );
  }

  Future<void> test_allowsFunctionAtTheLimit() async {
    await expectNoLints('''void g() {}\n\nvoid f() {\n${'  g();\n' * 58}}\n''');
  }

  Future<void> test_allowsLongerBuildMethods() async {
    await expectNoLints(
      '''void g() {}\n\nclass A {\n  void build() {\n${'    g();\n' * 90}  }\n}\n''',
    );
  }

  Future<void> test_reportsVeryLongBuildMethods() async {
    await expectLints(
      '''void g() {}\n\nclass A {\n  void [!build!]() {\n${'    g();\n' * 99}  }\n}\n''',
    );
  }
}
