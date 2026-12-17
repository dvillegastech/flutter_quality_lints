import '../catalog.dart';
import '../rule_doc.dart';

/// The folder name of the generated agent skill.
const String skillName = 'flutter-quality-lints';

const String _blockStart = '<!-- flutter_quality_lints:start -->';
const String _blockEnd = '<!-- flutter_quality_lints:end -->';

const String _workflow =
    '''1. **Get the findings.** Run the analyzer through the package CLI, which
   returns each finding together with why it matters and how to fix it:

   ```bash
   dart run flutter_quality_lints analyze --format json
   ```

   If that command is not available, try `flutter_quality_lints analyze
   --format json` (global install) and, as a last resort, `dart analyze`
   (the diagnostics are the same, look the rule up in the rule reference).
   Do not use `flutter analyze` for this: it does not report analyzer plugin
   diagnostics. When working on a task, limit the run to what you changed:
   add `--changed` (the files that differ from the last commit; `--changed
   --base main` for the whole branch) or pass paths, as in
   `dart run flutter_quality_lints analyze lib/features/cart`.

2. **Fix warnings first.** Warnings are bugs or leaks (lifecycle misuse,
   undisposed resources, hardcoded secrets). Infos are design and
   maintainability improvements. When the user asked for something else, fix
   the findings in the code you touched and report the rest instead of
   refactoring unrelated files.

3. **Apply the documented fix for the rule**, not the smallest edit that
   silences it. The `rules.<name>.howToFix` field of the JSON report says
   what a correct fix looks like and which shortcuts are wrong; the same text
   is printed by `dart run flutter_quality_lints explain <rule>`. When a
   recipe does not fit the code in front of you, or the fix needs a decision
   only the developer can make, make the smallest safe change and say so in
   your report instead of guessing.

4. **Verify.** Re-run the command from step 1 until the findings you worked on
   are gone, then run `dart analyze` and the project tests (`flutter test`,
   or `dart test` in a pure Dart package). A fix that breaks compilation or a
   test is not done. If the project has no tests, say that the change was
   only verified statically.

5. **Report.** Tell the user which rules you fixed and where, and list what
   you left alone and why.''';

const String _groundRules =
    '''- Keep behavior the same. These are refactors, not feature changes.
- Do not add `// ignore:` comments to make a finding disappear. Suppress only
  a confirmed false positive, with
  `// ignore: flutter_quality_lints/<rule>` and a comment that says why.
- A hardcoded secret that reached version control is compromised even after
  you remove it. Say so explicitly and tell the user to rotate it.
- Do not disable rules, change thresholds or edit `analysis_options.yaml`
  unless the user asks.
- If the project has a `flutter_quality_lints_baseline.json`, the findings in
  it are known debt and the report hides them (`summary.baselined`). Leave
  them alone unless you are asked to pay that debt down, and never run
  `--update-baseline` to make new findings disappear.
- When you write new Flutter code in this project, follow the rules from the
  start so the analyzer has nothing to report.''';

/// The `SKILL.md` of the agent skill.
String buildSkill() {
  final buffer = StringBuffer()
    ..writeln('---')
    ..writeln('name: $skillName')
    ..writeln(
      'description: Find and fix Flutter code quality problems with the '
      'flutter_quality_lints analyzer plugin (State lifecycle bugs, '
      'undisposed controllers, hardcoded secrets, layer violations, '
      'accessibility, long or deeply nested code). Use it whenever you '
      'write, review or refactor Dart/Flutter code in this project, before '
      'you say a Flutter change is finished, and when the user asks to '
      'improve code quality, clean up, fix lints or analyzer warnings, or '
      'review a pull request.',
    )
    ..writeln('---')
    ..writeln()
    ..writeln('# Flutter Quality Lints')
    ..writeln()
    ..writeln(
      'This project uses the `flutter_quality_lints` analyzer plugin. Its '
      'diagnostics show up in `dart analyze` and in the IDE under the '
      '`flutter_quality_lints/<rule>` namespace. Your job is to leave the '
      'code you touch free of them by fixing the underlying problem.',
    )
    ..writeln()
    ..writeln('## Workflow')
    ..writeln()
    ..writeln(_workflow)
    ..writeln()
    ..writeln('## Ground rules')
    ..writeln()
    ..writeln(_groundRules)
    ..writeln()
    ..writeln('## Rules at a glance')
    ..writeln()
    ..writeln(
      'Rules marked with * are warnings and are always on; the rest are '
      'enabled per project in `analysis_options.yaml`. Read '
      '[rules.md](rules.md) for the rationale, a bad/good example and the '
      'fix recipe of a rule before fixing it for the first time.',
    );
  for (final category in RuleCategory.values) {
    buffer
      ..writeln()
      ..writeln('**${category.label}**')
      ..writeln();
    for (final doc in allRuleDocs.where((doc) => doc.category == category)) {
      final marker = doc.enabledByDefault ? '*' : '';
      buffer.writeln('- `${doc.name}`$marker: ${doc.summary}');
    }
  }
  return buffer.toString();
}

/// The rule reference: every rule with its rationale, examples and fix.
String buildRulesReference({String title = 'Rule reference'}) {
  final buffer = StringBuffer()
    ..writeln('# $title')
    ..writeln()
    ..writeln(
      'Warnings are always on. Lints are enabled per project under '
      '`plugins: flutter_quality_lints: diagnostics:` in '
      '`analysis_options.yaml`.',
    );
  for (final category in RuleCategory.values) {
    buffer
      ..writeln()
      ..writeln('## ${category.label}');
    for (final doc in allRuleDocs.where((doc) => doc.category == category)) {
      buffer
        ..writeln()
        ..write(ruleToMarkdown(doc, headingLevel: 3));
    }
  }
  return buffer.toString();
}

/// The documentation of a single rule as Markdown.
String ruleToMarkdown(RuleDoc doc, {int headingLevel = 1}) {
  final kind = doc.enabledByDefault ? 'warning, always on' : 'lint, opt-in';
  final quickFix = doc.hasQuickFix ? ', has an IDE quick fix' : '';
  return (StringBuffer()
        ..writeln('${'#' * headingLevel} ${doc.name}')
        ..writeln()
        ..writeln('_${doc.category.label} · $kind${quickFix}_')
        ..writeln()
        ..writeln(doc.summary)
        ..writeln()
        ..writeln('**Why:** ${doc.rationale}')
        ..writeln()
        ..writeln('**Bad**')
        ..writeln()
        ..writeln('```dart')
        ..writeln(doc.bad.trim())
        ..writeln('```')
        ..writeln()
        ..writeln('**Good**')
        ..writeln()
        ..writeln('```dart')
        ..writeln(doc.good.trim())
        ..writeln('```')
        ..writeln()
        ..writeln('**How to fix:** ${doc.howToFix}'))
      .toString();
}

/// The block of instructions for `AGENTS.md`, the file most coding agents
/// read at the start of a session.
String buildAgentsBlock() {
  final buffer = StringBuffer()
    ..writeln(_blockStart)
    ..writeln('## Code quality (flutter_quality_lints)')
    ..writeln()
    ..writeln(
      'This project uses the `flutter_quality_lints` analyzer plugin. '
      'Before finishing any change to Dart code:',
    )
    ..writeln()
    ..writeln(_workflow)
    ..writeln()
    ..writeln(_groundRules)
    ..writeln()
    ..writeln(
      'Run `dart run flutter_quality_lints explain <rule>` for the '
      'rationale, an example and the fix recipe of a rule. Rules: '
      '${allRuleDocs.map((doc) => '`${doc.name}`').join(', ')}.',
    )
    ..writeln(_blockEnd);
  return buffer.toString();
}

/// Returns [existing] (the content of an `AGENTS.md` file) with the block of
/// this package added, or replaced when it is already there. Everything
/// outside the block is left untouched.
String upsertAgentsBlock(String existing) {
  final block = buildAgentsBlock();
  final start = existing.indexOf(_blockStart);
  final end = existing.indexOf(_blockEnd);
  if (start >= 0 && end > start) {
    var after = existing.substring(end + _blockEnd.length);
    if (after.startsWith('\n')) after = after.substring(1);
    return existing.substring(0, start) + block + after;
  }
  if (existing.trim().isEmpty) return '# AGENTS.md\n\n$block';
  final separator = existing.endsWith('\n\n')
      ? ''
      : existing.endsWith('\n')
      ? '\n'
      : '\n\n';
  return '$existing$separator$block';
}

/// A Markdown table per category that lists every rule. Used in the README.
String buildRulesTable() {
  final buffer = StringBuffer();
  for (final category in RuleCategory.values) {
    buffer
      ..writeln('**${category.label}**')
      ..writeln()
      ..writeln('| Rule | Default | Quick fix | Reports |')
      ..writeln('| --- | :-: | :-: | --- |');
    for (final doc in allRuleDocs.where((doc) => doc.category == category)) {
      buffer.writeln(
        '| [`${doc.name}`](doc/rules.md#${doc.name}) '
        '| ${doc.enabledByDefault ? 'warning' : 'opt-in'} '
        '| ${doc.hasQuickFix ? 'yes' : ''} '
        '| ${doc.summary.replaceFirst('Reports ', '').replaceAll('|', r'\|')} |',
      );
    }
    buffer.writeln();
  }
  return buffer.toString();
}

const String _tableStart = '<!-- rules:start -->';
const String _tableEnd = '<!-- rules:end -->';

/// Returns [readme] with the rules table between the `rules:start` and
/// `rules:end` markers regenerated.
String updateReadmeRules(String readme) {
  final start = readme.indexOf(_tableStart);
  final end = readme.indexOf(_tableEnd);
  if (start < 0 || end < start) {
    throw const FormatException('README.md has no rules markers.');
  }
  return '${readme.substring(0, start + _tableStart.length)}\n\n'
      '${buildRulesTable()}${readme.substring(end)}';
}
