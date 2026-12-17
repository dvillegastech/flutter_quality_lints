import 'package:flutter_quality_lints/src/rules/avoid_magic_numbers.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidMagicNumbersTest);
  });
}

@reflectiveTest
class AvoidMagicNumbersTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidMagicNumbers();
    super.setUp();
  }

  Future<void> test_reportsComparison() async {
    await expectLints(r'''
bool f(String password) => password.length < [!12!];
''');
  }

  Future<void> test_reportsArithmetic() async {
    await expectLints(r'''
double f(double subtotal) => subtotal * [!1.21!];
''');
  }

  Future<void> test_reportsNegativeNumber() async {
    await expectLints(r'''
bool f(int offset) => offset > -[!5!];
''');
  }

  Future<void> test_allowsCommonNumbers() async {
    await expectNoLints(r'''
bool f(int a) => a > 0 && a != 1 && a % 2 == 0;
int g(int a) => a * 100 + a ~/ 10;
double h(double a) => a * 0.5;
''');
  }

  Future<void> test_allowsNamedConstants() async {
    await expectNoLints(r'''
const minLength = 12 * 60;
final timeout = 30 * 1000;

class Limits {
  static const max = 3 * 7;
  static final other = 5 + 9;
}

int f(int a) {
  const factor = 42 * 3;
  return a * factor;
}
''');
  }

  Future<void> test_allowsDefaultValuesAndIndexes() async {
    await expectNoLints(r'''
int f(List<int> list, [int a = 3 * 7]) => list[3 + 4] + a;
''');
  }

  Future<void> test_allowsWidgetArguments() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f() => const SizedBox(width: 16, height: 24);
''');
  }

  Future<void> test_allowsLayoutArithmeticInWidgets() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

class Banner extends StatelessWidget {
  const Banner({super.key, required this.width});

  final double width;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: width * 0.75, height: width / 3 + 16);
}
''');
  }

  Future<void> test_allowsNamedLiteralExpressions() async {
    await expectLints(r'''
void show({required double aspectRatio}) {}

void f() {
  final seconds = 30 * 60;
  show(aspectRatio: 16 / 9);
  show(aspectRatio: seconds / [!9!]);
}
''');
  }
}
