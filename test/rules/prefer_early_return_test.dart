import 'package:flutter_quality_lints/src/rules/prefer_early_return.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferEarlyReturnTest);
  });
}

@reflectiveTest
class PreferEarlyReturnTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = PreferEarlyReturn();
    super.setUp();
  }

  Future<void> test_reportsWrappedBody() async {
    await expectLints(r'''
void g() {}

void f(bool ok) {
  [!if!] (ok) {
    g();
    g();
    g();
  }
}
''');
  }

  Future<void> test_reportsWrappedMethodBody() async {
    await expectLints(r'''
void g() {}

class A {
  void run(Object? value) {
    [!if!] (value != null) {
      g();
      g();
      g();
    }
  }
}
''');
  }

  Future<void> test_allowsElseBranches() async {
    await expectNoLints(r'''
void g() {}

void f(bool ok) {
  if (ok) {
    g();
    g();
    g();
  } else {
    g();
  }
}
''');
  }

  Future<void> test_allowsShortBodies() async {
    await expectNoLints(r'''
void g() {}

void f(bool ok) {
  if (ok) {
    g();
    g();
  }
}
''');
  }

  Future<void> test_allowsStatementsAroundTheIf() async {
    await expectNoLints(r'''
void g() {}

void f(bool ok) {
  g();
  if (ok) {
    g();
    g();
    g();
  }
}
''');
  }

  Future<void> test_allowsIfCase() async {
    await expectNoLints(r'''
void g() {}

void f(Object value) {
  if (value case int _) {
    g();
    g();
    g();
  }
}
''');
  }

  Future<void> test_allowsClosures() async {
    await expectNoLints(r'''
void g() {}

void run(void Function(bool) callback) {}

void f() {
  run((ok) {
    if (ok) {
      g();
      g();
      g();
    }
  });
}
''');
  }
}
