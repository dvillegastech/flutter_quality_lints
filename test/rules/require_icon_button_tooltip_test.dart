import 'package:flutter_quality_lints/src/rules/require_icon_button_tooltip.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(RequireIconButtonTooltipTest);
  });
}

@reflectiveTest
class RequireIconButtonTooltipTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = RequireIconButtonTooltip();
    super.setUp();
  }

  Future<void> test_reportsMissingTooltip() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f() => [!IconButton!](onPressed: () {}, icon: const Icon(null));
''');
  }

  Future<void> test_reportsNamedConstructor() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f() =>
    [!IconButton.filled!](onPressed: () {}, icon: const Icon(null));
''');
  }

  Future<void> test_allowsTooltip() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f() =>
    IconButton(onPressed: () {}, icon: const Icon(null), tooltip: 'Delete');
''');
  }
}
