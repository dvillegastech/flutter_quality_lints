import 'package:flutter_quality_lints/flutter_quality_lints.dart';
import 'package:flutter_quality_lints/src/agent/agent_files.dart';
import 'package:test/test.dart';

void main() {
  group('buildSkill', () {
    final skill = buildSkill();

    test('starts with the frontmatter agents use to discover the skill', () {
      expect(skill, startsWith('---\nname: flutter-quality-lints\n'));
      final frontmatter = skill.split('---')[1];
      expect(frontmatter, contains('description: '));
      // The description has to fit on one line to be valid YAML as written.
      expect(frontmatter.trim().split('\n'), hasLength(2));
    });

    test('lists every rule and points to the reference', () {
      for (final doc in allRuleDocs) {
        expect(skill, contains('`${doc.name}`'));
      }
      expect(skill, contains('(rules.md)'));
      expect(skill, contains('analyze --format json'));
    });
  });

  group('buildRulesReference', () {
    test('documents every rule with examples and the fix', () {
      final reference = buildRulesReference();
      for (final doc in allRuleDocs) {
        expect(reference, contains('### ${doc.name}'));
        expect(reference, contains(doc.howToFix));
        expect(reference, contains(doc.bad.trim()));
      }
    });
  });

  group('upsertAgentsBlock', () {
    test('creates the file content when there is none', () {
      final result = upsertAgentsBlock('');
      expect(
        result,
        startsWith('# AGENTS.md\n\n<!-- flutter_quality_lints:start -->'),
      );
      expect(result, endsWith('<!-- flutter_quality_lints:end -->\n'));
    });

    test('appends to existing instructions without touching them', () {
      const existing = '# Project\n\nUse tabs.\n';
      final result = upsertAgentsBlock(existing);
      expect(
        result,
        startsWith('$existing\n<!-- flutter_quality_lints:start -->'),
      );
    });

    test('replaces a previous block in place', () {
      const stale =
          '# Project\n\n<!-- flutter_quality_lints:start -->\nold\n'
          '<!-- flutter_quality_lints:end -->\n\n## After\n';
      final result = upsertAgentsBlock(stale);
      expect(result, isNot(contains('\nold\n')));
      expect(
        result,
        startsWith('# Project\n\n<!-- flutter_quality_lints:start -->'),
      );
      expect(
        result,
        endsWith('<!-- flutter_quality_lints:end -->\n\n## After\n'),
      );
      expect(upsertAgentsBlock(result), result, reason: 'idempotent');
    });
  });
}
