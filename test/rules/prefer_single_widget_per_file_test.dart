import 'package:flutter_quality_lints/src/rules/prefer_single_widget_per_file.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferSingleWidgetPerFileTest);
  });
}

@reflectiveTest
class PreferSingleWidgetPerFileTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = PreferSingleWidgetPerFile();
    super.setUp();
  }

  Future<void> test_reportsSecondAndThirdPublicWidgets() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

class A extends StatelessWidget {
  const A({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class [!B!] extends StatelessWidget {
  const B({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class [!C!] extends StatelessWidget {
  const C({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox();
}
''');
  }

  Future<void> test_allowsPrivateHelperWidgets() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

class A extends StatelessWidget {
  const A({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class _B extends StatelessWidget {
  const _B();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

const Widget helper = _B();
''');
  }

  Future<void> test_allowsStatefulWidgetWithItsState() async {
    await expectNoLints(pageState(emptyBuild));
  }

  Future<void> test_allowsFilesWithoutWidgets() async {
    await expectNoLints(r'''
class A {}

class B {}
''');
  }
}
