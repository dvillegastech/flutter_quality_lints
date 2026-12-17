import 'package:flutter_quality_lints/src/rules/avoid_nested_conditionals.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidNestedConditionalsTest);
  });
}

@reflectiveTest
class AvoidNestedConditionalsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidNestedConditionals();
    super.setUp();
  }

  Future<void> test_reportsFourthLevel() async {
    await expectLints(r'''
void f(bool a, bool b, bool c, bool d) {
  if (a) {
    if (b) {
      if (c) {
        [!if!] (d) {}
      }
    }
  }
}
''');
  }

  Future<void> test_reportsOnlyTheLevelThatCrossesTheLimit() async {
    await expectLints(r'''
void f(bool a, bool b, bool c, bool d, bool e) {
  if (a) {
    if (b) {
      if (c) {
        [!if!] (d) {
          if (e) {}
        }
      }
    }
  }
}
''');
  }

  Future<void> test_reportsNestingInsideElseBlocks() async {
    await expectLints(r'''
void f(bool a, bool b, bool c, bool d) {
  if (a) {
  } else {
    if (b) {
      if (c) {
        [!if!] (d) {}
      }
    }
  }
}
''');
  }

  Future<void> test_allowsThreeLevels() async {
    await expectNoLints(r'''
void f(bool a, bool b, bool c) {
  if (a) {
    if (b) {
      if (c) {}
    }
  }
}
''');
  }

  Future<void> test_allowsElseIfChains() async {
    await expectNoLints(r'''
void f(bool a, bool b, bool c, bool d, bool e) {
  if (a) {
  } else if (b) {
  } else if (c) {
  } else if (d) {
  } else if (e) {}
}
''');
  }

  Future<void> test_countsEachFunctionSeparately() async {
    await expectNoLints(r'''
void f(bool a, bool b, bool c, bool d) {
  if (a) {
    if (b) {
      if (c) {
        void g() {
          if (d) {}
        }

        g();
      }
    }
  }
}
''');
  }
}
