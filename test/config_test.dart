import 'package:flutter_quality_lints/src/config.dart';
import 'package:flutter_quality_lints/src/rules/avoid_long_methods.dart';
import 'package:flutter_quality_lints/src/rules/avoid_magic_numbers.dart';
import 'package:flutter_quality_lints/src/rules/avoid_nested_conditionals.dart';
import 'package:flutter_quality_lints/src/rules/enforce_layer_dependencies.dart';
import 'package:flutter_quality_lints/src/rules/prefer_early_return.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/flutter_stubs.dart';

void main() {
  group('QualityConfig.parse', () {
    test('uses the defaults without a section', () {
      final config = QualityConfig.parse('linter:\n  rules: []\n');
      expect(config.maxMethodLines, 60);
      expect(config.maxBuildLines, 100);
      expect(config.maxNestingDepth, 3);
      expect(config.minEarlyReturnStatements, 3);
      expect(config.allowedNumbers, QualityConfig.defaultAllowedNumbers);
      expect(config.dataFolders, {'data', 'infrastructure'});
    });

    test('reads every option', () {
      final config = QualityConfig.parse('''
flutter_quality_lints:
  avoid_long_methods:
    max_lines: 80
    max_build_lines: 150
  avoid_nested_conditionals:
    max_depth: 2
  prefer_early_return:
    min_statements: 5
  avoid_magic_numbers:
    allowed: [0, 1, 24, 0.25]
  enforce_layer_dependencies:
    presentation: [views]
    domain: [core]
    data: [repositories, services]
''');
      expect(config.maxMethodLines, 80);
      expect(config.maxBuildLines, 150);
      expect(config.maxNestingDepth, 2);
      expect(config.minEarlyReturnStatements, 5);
      expect(config.allowedNumbers, [0, 1, 24, 0.25]);
      expect(config.presentationFolders, {'views'});
      expect(config.domainFolders, {'core'});
      expect(config.dataFolders, {'repositories', 'services'});
    });

    test('ignores values of the wrong type instead of failing', () {
      final config = QualityConfig.parse('''
flutter_quality_lints:
  avoid_long_methods:
    max_lines: lots
    max_build_lines: -5
  avoid_nested_conditionals: 4
  enforce_layer_dependencies:
    domain: []
''');
      expect(config.maxMethodLines, 60);
      expect(config.maxBuildLines, 100);
      expect(config.maxNestingDepth, 3);
      expect(config.domainFolders, {'domain'});
    });

    test('ignores invalid YAML', () {
      expect(QualityConfig.parse('a: [unclosed').maxMethodLines, 60);
    });
  });

  defineReflectiveSuite(() {
    defineReflectiveTests(ConfiguredLongMethodsTest);
    defineReflectiveTests(ConfiguredNestedConditionalsTest);
    defineReflectiveTests(ConfiguredEarlyReturnTest);
    defineReflectiveTests(ConfiguredMagicNumbersTest);
    defineReflectiveTests(ConfiguredLayersTest);
  });
}

@reflectiveTest
class ConfiguredLongMethodsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidLongMethods();
    super.setUp();
    configure('''
flutter_quality_lints:
  avoid_long_methods:
    max_lines: 5
''');
  }

  Future<void> test_usesTheConfiguredLimit() async {
    await expectLints('''
void g() {}

void [!f!]() {
  g();
  g();
  g();
  g();
}

void short() {
  g();
  g();
  g();
}
''');
  }

  Future<void> test_ignoresTestFiles() async {
    final file = newFile('$testPackageRootPath/test/some_test.dart', '''
void g() {}

void main() {
  g();
  g();
  g();
  g();
}
''');
    await assertNoDiagnosticsInFile(file.path);
  }
}

@reflectiveTest
class ConfiguredNestedConditionalsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidNestedConditionals();
    super.setUp();
    configure('''
flutter_quality_lints:
  avoid_nested_conditionals:
    max_depth: 1
''');
  }

  Future<void> test_usesTheConfiguredDepth() async {
    await expectLints('''
void f(bool a, bool b) {
  if (a) {
    [!if!] (b) {}
  }
}
''');
  }
}

@reflectiveTest
class ConfiguredEarlyReturnTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = PreferEarlyReturn();
    super.setUp();
    configure('''
flutter_quality_lints:
  prefer_early_return:
    min_statements: 1
''');
  }

  Future<void> test_usesTheConfiguredMinimum() async {
    await expectLints('''
void g() {}

void f(bool ok) {
  [!if!] (ok) {
    g();
  }
}
''');
  }
}

@reflectiveTest
class ConfiguredMagicNumbersTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidMagicNumbers();
    super.setUp();
    configure('''
flutter_quality_lints:
  avoid_magic_numbers:
    allowed: [24, 60]
''');
  }

  Future<void> test_usesTheConfiguredList() async {
    await expectLints('''
int minutes(int days) => days * 24 * 60;

bool many(int count) => count > [!10!];
''');
  }
}

@reflectiveTest
class ConfiguredLayersTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = EnforceLayerDependencies();
    super.setUp();
    configure('''
flutter_quality_lints:
  enforce_layer_dependencies:
    domain: [core]
    data: [services]
''');
  }

  Future<void> test_usesTheConfiguredFolders() async {
    newFile('$testPackageLibPath/services/api.dart', 'class Api {}\n');
    await expectLints('''
import [!'../services/api.dart'!];

Api? api;
''', path: 'core/use_case.dart');
  }

  Future<void> test_defaultFolderNamesNoLongerApply() async {
    newFile('$testPackageLibPath/data/api.dart', 'class Api {}\n');
    await expectNoLints('''
import '../data/api.dart';

Api? api;
''', path: 'domain/use_case.dart');
  }
}
