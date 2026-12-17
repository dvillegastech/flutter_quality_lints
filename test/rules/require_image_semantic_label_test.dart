import 'package:flutter_quality_lints/src/rules/require_image_semantic_label.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(RequireImageSemanticLabelTest);
  });
}

@reflectiveTest
class RequireImageSemanticLabelTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = RequireImageSemanticLabel();
    super.setUp();
  }

  Future<void> test_reportsUnlabeledNetworkImage() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f() => const [!Image.network!]('https://example.com/a.png');
''');
  }

  Future<void> test_reportsUnlabeledAssetImage() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f() => const [!Image.asset!]('assets/a.png');
''');
  }

  Future<void> test_allowsSemanticLabel() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f() =>
    const Image.asset('assets/a.png', semanticLabel: 'Company logo');
''');
  }

  Future<void> test_allowsDecorativeImages() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f() =>
    const Image.asset('assets/a.png', excludeFromSemantics: true);
''');
  }
}
