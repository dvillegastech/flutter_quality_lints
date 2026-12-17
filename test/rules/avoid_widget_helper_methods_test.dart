import 'package:flutter_quality_lints/src/rules/avoid_widget_helper_methods.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidWidgetHelperMethodsTest);
  });
}

@reflectiveTest
class AvoidWidgetHelperMethodsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidWidgetHelperMethods();
    super.setUp();
  }

  Future<void> test_reportsHelperInStatelessWidget() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

class Profile extends StatelessWidget {
  const Profile({super.key});

  Widget [!_buildHeader!]() => const Text('a');

  @override
  Widget build(BuildContext context) => _buildHeader();
}
''');
  }

  Future<void> test_reportsHelperInState() async {
    await expectLints(
      pageState(r'''
  Text [!_title!](String text) => Text(text);
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_allowsBuildAndOverrides() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

abstract class Base extends StatelessWidget {
  const Base({super.key});

  Widget header();
}

class Profile extends Base {
  const Profile({super.key});

  @override
  Widget header() => const Text('a');

  @override
  Widget build(BuildContext context) => header();
}
''');
  }

  Future<void> test_allowsStaticFactories() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

class Profile extends StatelessWidget {
  const Profile({super.key});

  static Widget placeholder() => const SizedBox();

  @override
  Widget build(BuildContext context) => placeholder();
}
''');
  }

  Future<void> test_allowsMethodsOutsideWidgets() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

class TileFactory {
  Widget make() => const Text('a');
}
''');
  }

  Future<void> test_allowsNonWidgetReturnTypes() async {
    await expectNoLints(
      pageState(r'''
  String _label() => 'a';
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_allowsBuilderCallbacks() async {
    await expectNoLints(
      pageState(r'''
  Widget _buildItem(BuildContext context, int index) => const SizedBox();

  @override
  Widget build(BuildContext context) =>
      ListView.builder(itemCount: 3, itemBuilder: _buildItem);
'''),
    );
  }
}
