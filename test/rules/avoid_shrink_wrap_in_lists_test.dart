import 'package:flutter_quality_lints/src/rules/avoid_shrink_wrap_in_lists.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidShrinkWrapInListsTest);
  });
}

@reflectiveTest
class AvoidShrinkWrapInListsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidShrinkWrapInLists();
    super.setUp();
  }

  Future<void> test_reportsListView() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f() => const ListView([!shrinkWrap: true!]);
''');
  }

  Future<void> test_reportsListViewBuilder() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f() => ListView.builder(
  [!shrinkWrap: true!],
  itemCount: 3,
  itemBuilder: (context, index) => const SizedBox(),
);
''');
  }

  Future<void> test_reportsGridView() async {
    await expectLints(r'''
import 'package:flutter/material.dart';

Widget f() => const GridView([!shrinkWrap: true!]);
''');
  }

  Future<void> test_allowsShrinkWrapFalse() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f() => const ListView(shrinkWrap: false);
''');
  }

  Future<void> test_allowsDefault() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

Widget f() => const ListView();
''');
  }

  Future<void> test_ignoresOtherClasses() async {
    await expectNoLints(r'''
class Box {
  const Box({this.shrinkWrap = false});
  final bool shrinkWrap;
}

const box = Box(shrinkWrap: true);
''');
  }
}
