import 'package:flutter_quality_lints/src/rules/prefer_media_query_aspect_methods.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferMediaQueryAspectMethodsTest);
  });
}

@reflectiveTest
class PreferMediaQueryAspectMethodsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = PreferMediaQueryAspectMethods();
    super.setUp();
  }

  Future<void> test_reportsSize() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

double f(BuildContext context) =>
    [!MediaQuery.of(context).size!].width;
''');
  }

  Future<void> test_reportsViewInsets() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

double f(BuildContext context) =>
    [!MediaQuery.of(context).viewInsets!].bottom;
''');
  }

  Future<void> test_allowsAspectMethods() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

double f(BuildContext context) => MediaQuery.sizeOf(context).width;
''');
  }

  Future<void> test_allowsOtherMembers() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

MediaQueryData f(BuildContext context) => MediaQuery.of(context).copyWith();

MediaQueryData g(BuildContext context) => MediaQuery.of(context);
''');
  }

  Future<void> test_ignoresOtherOfMethods() async {
    await expectNoLints(r'''
class Size {}

class Theme {
  static Theme of(Object context) => Theme();
  Size get size => Size();
}

Size f(Object context) => Theme.of(context).size;
''');
  }
}
