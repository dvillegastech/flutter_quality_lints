import 'package:flutter_quality_lints/src/rules/avoid_flutter_imports_in_domain.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidFlutterImportsInDomainTest);
  });
}

@reflectiveTest
class AvoidFlutterImportsInDomainTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidFlutterImportsInDomain();
    super.setUp();
  }

  Future<void> test_reportsMaterialInDomain() async {
    await expectLints(r'''
import [!'package:flutter/material.dart'!];

const Widget? icon = null;
''', path: 'domain/entities/category.dart');
  }

  Future<void> test_reportsWidgetsInFeatureDomain() async {
    await expectLints(r'''
import [!'package:flutter/widgets.dart'!];

const Widget? icon = null;
''', path: 'features/shop/domain/category.dart');
  }

  Future<void> test_allowsFoundationInDomain() async {
    await expectNoLints(r'''
import 'package:flutter/foundation.dart';

final counter = ValueNotifier<int>(0);
''', path: 'domain/counter.dart');
  }

  Future<void> test_allowsMaterialInPresentation() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

const Widget? icon = null;
''', path: 'presentation/category_icon.dart');
  }
}
