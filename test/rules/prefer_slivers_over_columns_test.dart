import 'package:flutter_quality_lints/src/rules/prefer_slivers_over_columns.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferSliversOverColumnsTest);
  });
}

@reflectiveTest
class PreferSliversOverColumnsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = PreferSliversOverColumns();
    super.setUp();
  }

  Future<void> test_reportsCollectionFor() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f(List<String> items) => SingleChildScrollView(
  child: [!Column!](children: [for (final item in items) Text(item)]),
);
''');
  }

  Future<void> test_reportsMapToList() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f(List<String> items) => SingleChildScrollView(
  child: [!Column!](children: items.map((item) => Text(item)).toList()),
);
''');
  }

  Future<void> test_reportsSpreadThroughOtherWidgets() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f(List<String> items) => SingleChildScrollView(
  child: Padding(
    child: [!Column!](
      children: [const Text('title'), ...items.map((item) => Text(item))],
    ),
  ),
);
''');
  }

  Future<void> test_allowsFixedChildren() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f() => const SingleChildScrollView(
  child: Column(children: [Text('a'), Text('b')]),
);
''');
  }

  Future<void> test_allowsSpreadOfLiteralList() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f(bool more) => SingleChildScrollView(
  child: Column(
    children: [
      const Text('a'),
      if (more) ...[const Text('b'), const Text('c')],
      ...[const Text('d')],
    ],
  ),
);
''');
  }

  Future<void> test_allowsColumnOutsideScrollView() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f(List<String> items) =>
    Column(children: [for (final item in items) Text(item)]);
''');
  }

  Future<void> test_allowsColumnInHorizontalScrollView() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f(List<String> items) => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Column(children: [for (final item in items) Text(item)]),
);
''');
  }
}
