import 'package:flutter_quality_lints/src/rules/avoid_inline_future_in_builder.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidInlineFutureInBuilderTest);
  });
}

@reflectiveTest
class AvoidInlineFutureInBuilderTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidInlineFutureInBuilder();
    super.setUp();
  }

  Future<void> test_reportsFutureCreatedInBuild() async {
    await expectLints(
      pageState(r'''
  @override
  Widget build(BuildContext context) => FutureBuilder<int>(
    future: [!fetch()!],
    builder: (context, snapshot) => const SizedBox(),
  );
'''),
    );
  }

  Future<void> test_reportsStreamCreatedInBuild() async {
    await expectLints(
      pageState(r'''
  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
    stream: [!ticks()!],
    builder: (context, snapshot) => const SizedBox(),
  );
'''),
    );
  }

  Future<void> test_reportsInsideNestedBuilders() async {
    await expectLints(
      pageState(r'''
  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) => FutureBuilder<int>(
      future: [!Future.value(1)!],
      builder: (context, snapshot) => const SizedBox(),
    ),
  );
'''),
    );
  }

  Future<void> test_allowsStoredFuture() async {
    await expectNoLints(
      pageState(r'''
  late final Future<int> _future = fetch();

  @override
  Widget build(BuildContext context) => FutureBuilder<int>(
    future: _future,
    builder: (context, snapshot) => const SizedBox(),
  );
'''),
    );
  }

  Future<void> test_allowsFutureOutsideBuild() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Future<int> fetch() async => 1;

Widget make() => FutureBuilder<int>(
  future: fetch(),
  builder: (context, snapshot) => const SizedBox(),
);
''');
  }
}
