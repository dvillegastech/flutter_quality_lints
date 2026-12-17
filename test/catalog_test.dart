import 'dart:io';

import 'package:flutter_quality_lints/flutter_quality_lints.dart';
import 'package:flutter_quality_lints/src/agent/agent_files.dart';
import 'package:flutter_quality_lints/src/version.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('rule catalog', () {
    test('rule names are unique and snake_case', () {
      final names = [for (final rule in allRules) rule.name];
      expect(names.toSet(), hasLength(names.length));
      for (final name in names) {
        expect(name, matches(RegExp(r'^[a-z]+(_[a-z]+)+$')));
      }
    });

    test('documentation matches the analyzer rule it describes', () {
      for (final entry in allRules) {
        final rule = entry.create();
        expect(rule.name, entry.doc.name);
        expect(rule.diagnosticCodes.single.lowerCaseName, entry.doc.name);
      }
    });

    test('every rule is fully documented', () {
      for (final doc in allRuleDocs) {
        for (final text in [
          doc.summary,
          doc.rationale,
          doc.bad,
          doc.good,
          doc.howToFix,
        ]) {
          expect(text.trim(), isNotEmpty, reason: doc.name);
        }
        expect(doc.bad, isNot(doc.good), reason: doc.name);
      }
    });

    test('ruleDocFor finds rules by name', () {
      expect(
        ruleDocFor('avoid_hardcoded_secrets')?.category,
        RuleCategory.security,
      );
      expect(ruleDocFor('not_a_rule'), isNull);
    });
  });

  group('presets', () {
    test('only contain opt-in lints that exist', () {
      final optIn = {
        for (final doc in allRuleDocs)
          if (!doc.enabledByDefault) doc.name,
      };
      for (final preset in Preset.values) {
        expect(optIn, containsAll(preset.lints), reason: preset.name);
      }
    });

    test('grow from minimal to strict', () {
      expect(Preset.minimal.lints, isEmpty);
      expect(Preset.recommended.lints, isNotEmpty);
      expect(Preset.strict.lints, containsAll(Preset.recommended.lints));
      expect(
        Preset.strict.lints.length,
        allRuleDocs.where((doc) => !doc.enabledByDefault).length,
      );
    });
  });

  group('generated files', () {
    test('version constant matches pubspec.yaml', () {
      final pubspec =
          loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
      expect(packageVersion, pubspec['version']);
    });

    test('doc/rules.md is up to date', () {
      expect(
        File('doc/rules.md').readAsStringSync(),
        buildRulesReference(title: 'Rules'),
        reason: 'Run: dart run tool/generate_docs.dart',
      );
    });

    test('README rules table is up to date', () {
      final readme = File('README.md').readAsStringSync();
      expect(
        readme,
        updateReadmeRules(readme),
        reason: 'Run: dart run tool/generate_docs.dart',
      );
      for (final doc in allRuleDocs) {
        expect(readme, contains('`${doc.name}`'), reason: doc.name);
      }
    });
  });
}
