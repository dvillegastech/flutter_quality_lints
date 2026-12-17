import 'dart:convert';
import 'dart:io';

import 'package:flutter_quality_lints/src/cli/options_editor.dart';
import 'package:flutter_quality_lints/src/cli/report.dart';
import 'package:flutter_quality_lints/src/cli/runner.dart';
import 'package:flutter_quality_lints/flutter_quality_lints.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

Map<String, Object?> _diagnostic(
  String root,
  String code, {
  String severity = 'INFO',
  String file = 'lib/main.dart',
  int line = 1,
}) => {
  'code': code,
  'severity': severity,
  'type': 'LINT',
  'location': {
    'file': p.join(root, file),
    'range': {
      'start': {'offset': 0, 'line': line, 'column': 3},
      'end': {'offset': 5, 'line': line, 'column': 8},
    },
  },
  'problemMessage': 'Problem with $code.',
  'correctionMessage': 'Fix $code.',
};

void main() {
  late Directory project;
  late StringBuffer out;
  late StringBuffer err;
  late List<List<String>> analyzerCalls;
  late List<Map<String, Object?>> diagnostics;
  late List<List<String>> gitCalls;
  late Map<String, String> gitOutput;

  CliEnvironment environment() => CliEnvironment(
    out: out,
    err: err,
    directory: project.path,
    runAnalyzer: (arguments, workingDirectory) async {
      analyzerCalls.add(arguments);
      return ProcessResult(
        0,
        diagnostics.isEmpty ? 0 : 2,
        jsonEncode({'version': 1, 'diagnostics': diagnostics}),
        '',
      );
    },
    runGit: (arguments, workingDirectory) async {
      gitCalls.add(arguments);
      final output = gitOutput[arguments.first];
      return output == null
          ? ProcessResult(0, 128, '', 'fatal: not a git repository')
          : ProcessResult(0, 0, output, '');
    },
  );

  Future<int> run(List<String> arguments) =>
      runCli(arguments, environment: environment());

  File options() => File(p.join(project.path, 'analysis_options.yaml'));

  setUp(() {
    project = Directory.systemTemp.createTempSync('fql_cli_test');
    out = StringBuffer();
    err = StringBuffer();
    analyzerCalls = [];
    diagnostics = [];
    gitCalls = [];
    gitOutput = {};
  });

  void writeSource(String path, String content) =>
      File(p.join(project.path, path))
        ..createSync(recursive: true)
        ..writeAsStringSync(content);

  tearDown(() => project.deleteSync(recursive: true));

  group('enablePlugin', () {
    test('adds the plugin section and keeps the rest of the file', () {
      const original =
          'include: package:flutter_lints/flutter.yaml\n'
          '\n'
          '# Team conventions.\n'
          'linter:\n'
          '  rules:\n'
          '    prefer_single_quotes: true\n';
      final updated = enablePlugin(original, preset: Preset.recommended);

      expect(updated, startsWith(original));
      expect(updated, contains('\n\nplugins:\n'));
      final plugin =
          (loadYaml(updated) as YamlMap)['plugins']['flutter_quality_lints']
              as YamlMap;
      expect(plugin['version'], startsWith('^'));
      expect((plugin['diagnostics'] as YamlMap).keys, Preset.recommended.lints);
      expect(isPluginEnabled(updated), isTrue);
      expect(isPluginEnabled(original), isFalse);
    });

    test('keeps lints that were configured by hand', () {
      const original =
          'plugins:\n'
          '  other_plugin: ^2.0.0\n'
          '  flutter_quality_lints:\n'
          '    version: ^0.1.0\n'
          '    diagnostics:\n'
          '      prefer_early_return: false\n';
      final updated = enablePlugin(original, preset: Preset.strict);
      final plugins = (loadYaml(updated) as YamlMap)['plugins'] as YamlMap;
      final diagnostics =
          plugins['flutter_quality_lints']['diagnostics'] as YamlMap;

      expect(plugins['other_plugin'], '^2.0.0');
      expect(diagnostics['prefer_early_return'], isFalse);
      expect(diagnostics['avoid_magic_numbers'], isTrue);
    });

    test('minimal preset enables the plugin without lints', () {
      final updated = enablePlugin('', preset: Preset.minimal, path: '../x');
      final plugin =
          (loadYaml(updated) as YamlMap)['plugins']['flutter_quality_lints']
              as YamlMap;
      expect(plugin['path'], '../x');
      expect(plugin.containsKey('diagnostics'), isFalse);
      expect(plugin.containsKey('version'), isFalse);
    });

    test('rejects files that are not a YAML map', () {
      expect(
        () => enablePlugin('- a\n- b\n', preset: Preset.recommended),
        throwsFormatException,
      );
    });
  });

  group('init', () {
    test('creates analysis_options.yaml', () async {
      expect(await run(['init']), exitOk);
      expect(isPluginEnabled(options().readAsStringSync()), isTrue);
      expect(out.toString(), contains('Created analysis_options.yaml'));
    });

    test('rejects unknown presets', () async {
      expect(await run(['init', '--preset', 'nope']), exitUsage);
      expect(options().existsSync(), isFalse);
    });
  });

  group('analyze', () {
    setUp(() async {
      await run(['init']);
      out.clear();
    });

    test('asks to run init when the plugin is not enabled', () async {
      options().deleteSync();
      expect(await run(['analyze']), exitUsage);
      expect(err.toString(), contains('init'));
      expect(analyzerCalls, isEmpty);
    });

    test('reports a clean project', () async {
      expect(await run(['analyze', 'lib']), exitOk);
      expect(out.toString(), 'No issues found.\n');
      expect(analyzerCalls.single, ['--format=json', 'lib']);
    });

    test('keeps only the findings of the plugin', () async {
      diagnostics = [
        _diagnostic(project.path, 'avoid_print'),
        _diagnostic(project.path, 'prefer_early_return', line: 7),
      ];
      expect(await run(['analyze']), exitOk, reason: 'infos do not fail');
      expect(out.toString(), contains('lib/main.dart'));
      expect(out.toString(), contains('(prefer_early_return)'));
      expect(out.toString(), isNot(contains('avoid_print')));

      out.clear();
      await run(['analyze', '--all']);
      expect(out.toString(), contains('(avoid_print)'));
    });

    test('exit code follows --fail-on', () async {
      diagnostics = [
        _diagnostic(
          project.path,
          'avoid_hardcoded_secrets',
          severity: 'WARNING',
        ),
      ];
      expect(await run(['analyze']), exitIssuesFound);
      expect(await run(['analyze', '--fail-on', 'error']), exitOk);
      expect(await run(['analyze', '--fail-on', 'never']), exitOk);

      diagnostics = [_diagnostic(project.path, 'prefer_early_return')];
      expect(await run(['analyze', '--fail-on', 'info']), exitIssuesFound);
    });

    test('json output embeds the fix recipe of each violated rule', () async {
      diagnostics = [
        _diagnostic(
          project.path,
          'avoid_hardcoded_secrets',
          severity: 'WARNING',
          file: 'lib/b.dart',
        ),
        _diagnostic(project.path, 'prefer_early_return', file: 'lib/a.dart'),
        _diagnostic(
          project.path,
          'prefer_early_return',
          file: 'lib/a.dart',
          line: 9,
        ),
      ];
      await run(['analyze', '--format', 'json']);
      final json = jsonDecode(out.toString()) as Map<String, Object?>;
      final summary = json['summary'] as Map<String, Object?>;
      final findings = (json['findings'] as List<Object?>)
          .cast<Map<String, Object?>>();
      final rules = json['rules'] as Map<String, Object?>;

      expect(summary['total'], 3);
      expect(summary['warnings'], 1);
      expect(summary['files'], 2);
      expect(summary['byRule'], {
        'prefer_early_return': 2,
        'avoid_hardcoded_secrets': 1,
      });
      expect(findings.map((f) => '${f['file']}:${f['line']}'), [
        'lib/a.dart:1',
        'lib/a.dart:9',
        'lib/b.dart:1',
      ]);
      expect(findings.last['category'], 'security');
      expect(rules.keys, ['prefer_early_return', 'avoid_hardcoded_secrets']);
      expect(
        (rules['prefer_early_return'] as Map)['howToFix'],
        ruleDocFor('prefer_early_return')!.howToFix,
      );
    });

    test('--rule narrows the report', () async {
      diagnostics = [
        _diagnostic(project.path, 'prefer_early_return'),
        _diagnostic(project.path, 'avoid_magic_numbers'),
      ];
      await run(['analyze', '--rule', 'avoid_magic_numbers']);
      expect(out.toString(), contains('avoid_magic_numbers'));
      expect(out.toString(), isNot(contains('prefer_early_return')));

      expect(await run(['analyze', '--rule', 'nope']), exitUsage);
    });

    test('markdown output is a table plus the fixes', () async {
      diagnostics = [_diagnostic(project.path, 'prefer_early_return')];
      await run(['analyze', '--format', 'markdown']);
      expect(out.toString(), contains('| `lib/main.dart:1` | info |'));
      expect(out.toString(), contains('**How to fix:**'));
    });

    test('reports analyzer crashes instead of a clean result', () async {
      var attempts = 0;
      final env = CliEnvironment(
        out: out,
        err: err,
        directory: project.path,
        runAnalyzer: (_, _) async {
          attempts++;
          return ProcessResult(0, 255, '', 'boom');
        },
      );
      expect(await runCli(['analyze'], environment: env), exitUsage);
      expect(attempts, 2, reason: 'retries once');
      expect(err.toString(), contains('boom'));
      expect(out.toString(), isEmpty);

      expect(
        await runCli(['analyze', '--format', 'json'], environment: env),
        exitUsage,
      );
      final json = jsonDecode(out.toString()) as Map<String, Object?>;
      expect(json['error'], contains('dart analyze failed'));
      expect(json.containsKey('findings'), isFalse);
    });

    test('retries when the analysis server crashes on start-up', () async {
      var attempts = 0;
      final env = CliEnvironment(
        out: out,
        err: err,
        directory: project.path,
        runAnalyzer: (_, _) async => ++attempts == 1
            ? ProcessResult(0, 255, '', 'boom')
            : ProcessResult(0, 0, '{"version":1,"diagnostics":[]}', ''),
      );
      expect(await runCli(['analyze'], environment: env), exitOk);
      expect(out.toString(), 'No issues found.\n');
    });
  });

  group('baseline', () {
    File baseline() =>
        File(p.join(project.path, 'flutter_quality_lints_baseline.json'));

    setUp(() async {
      await run(['init']);
      out.clear();
      writeSource('lib/main.dart', 'first();\nsecond();\nthird();\n');
      diagnostics = [
        _diagnostic(project.path, 'prefer_early_return', line: 1),
        _diagnostic(
          project.path,
          'avoid_hardcoded_secrets',
          severity: 'WARNING',
          line: 2,
        ),
      ];
    });

    test('--update-baseline records the findings and hides them', () async {
      expect(await run(['analyze', '--update-baseline']), exitOk);
      expect(out.toString(), contains('Recorded 2 findings'));
      final json =
          jsonDecode(baseline().readAsStringSync()) as Map<String, Object?>;
      expect((json['findings'] as Map)['lib/main.dart'], hasLength(2));

      out.clear();
      expect(await run(['analyze']), exitOk);
      expect(
        out.toString(),
        'No issues found. (2 known findings hidden by the baseline.)\n',
      );
    });

    test('known findings stay hidden when lines move', () async {
      await run(['analyze', '--update-baseline']);
      writeSource('lib/main.dart', '// new\n\nfirst();\nsecond();\n');
      diagnostics = [
        _diagnostic(project.path, 'prefer_early_return', line: 3),
        _diagnostic(
          project.path,
          'avoid_hardcoded_secrets',
          severity: 'WARNING',
          line: 4,
        ),
      ];
      out.clear();
      expect(await run(['analyze']), exitOk);
      expect(out.toString(), startsWith('No issues found.'));
    });

    test('new findings are reported', () async {
      await run(['analyze', '--update-baseline']);
      diagnostics = [
        ...diagnostics,
        // Same rule on a different line of code.
        _diagnostic(
          project.path,
          'avoid_hardcoded_secrets',
          severity: 'WARNING',
          line: 3,
        ),
        // Same line as a known finding, different rule.
        _diagnostic(project.path, 'avoid_magic_numbers', line: 1),
      ];
      out.clear();
      expect(await run(['analyze', '--format', 'json']), exitIssuesFound);
      final json = jsonDecode(out.toString()) as Map<String, Object?>;
      final summary = json['summary'] as Map<String, Object?>;
      expect(summary['total'], 2);
      expect(summary['baselined'], 2);
      expect(
        (json['findings'] as List).map(
          (f) => '${(f as Map)['rule']}:${f['line']}',
        ),
        ['avoid_magic_numbers:1', 'avoid_hardcoded_secrets:3'],
      );
    });

    test(
      'a duplicated line only hides as many findings as were known',
      () async {
        await run(['analyze', '--update-baseline']);
        writeSource('lib/main.dart', 'first();\nsecond();\nsecond();\n');
        diagnostics = [
          ...diagnostics,
          _diagnostic(
            project.path,
            'avoid_hardcoded_secrets',
            severity: 'WARNING',
            line: 3,
          ),
        ];
        out.clear();
        await run(['analyze']);
        expect(out.toString(), contains('1 issues'));
        expect(out.toString(), contains('2 known findings hidden'));
      },
    );

    test('--no-baseline shows everything', () async {
      await run(['analyze', '--update-baseline']);
      out.clear();
      expect(await run(['analyze', '--no-baseline']), exitIssuesFound);
      expect(out.toString(), contains('2 issues'));
    });

    test('--update-baseline must cover the whole project', () async {
      expect(await run(['analyze', '--update-baseline', 'lib']), exitUsage);
      expect(
        await run(['analyze', '--update-baseline', '--changed']),
        exitUsage,
      );
      expect(baseline().existsSync(), isFalse);
    });

    test('a corrupt baseline is an error, not a clean report', () async {
      baseline().writeAsStringSync('not json');
      expect(await run(['analyze']), exitUsage);
      expect(err.toString(), contains('baseline'));
    });
  });

  group('--changed', () {
    setUp(() async {
      await run(['init']);
      out.clear();
    });

    test('analyzes modified and untracked Dart files', () async {
      writeSource('lib/a.dart', '');
      writeSource('lib/new.dart', '');
      gitOutput = {
        'merge-base': 'abc123\n',
        'diff': 'lib/a.dart\nlib/deleted.dart\n',
        'ls-files': 'lib/new.dart\n',
      };
      expect(await run(['analyze', '--changed', '--base', 'main']), exitOk);
      expect(analyzerCalls.single, [
        '--format=json',
        'lib/a.dart',
        'lib/new.dart',
      ]);
      expect(gitCalls.first, ['merge-base', 'main', 'HEAD']);
      expect(gitCalls[1], containsAll(['diff', 'abc123', '*.dart']));
    });

    test('does not run the analyzer when nothing changed', () async {
      gitOutput = {'merge-base': 'abc\n', 'diff': '', 'ls-files': ''};
      expect(await run(['analyze', '--changed']), exitOk);
      expect(out.toString(), 'No changed Dart files.\n');
      expect(analyzerCalls, isEmpty);

      out.clear();
      await run(['analyze', '--changed', '--format', 'json']);
      expect((jsonDecode(out.toString()) as Map)['findings'], isEmpty);
    });

    test('fails outside a git repository', () async {
      expect(await run(['analyze', '--changed']), exitUsage);
      expect(err.toString(), contains('git repository'));
      expect(analyzerCalls, isEmpty);
    });

    test('cannot be combined with paths', () async {
      expect(await run(['analyze', '--changed', 'lib']), exitUsage);
    });
  });

  group('rules and explain', () {
    test('rules lists the catalog', () async {
      expect(await run(['rules']), exitOk);
      expect(out.toString().trim().split('\n'), hasLength(allRuleDocs.length));

      out.clear();
      await run(['rules', '--format', 'json']);
      expect(jsonDecode(out.toString()), hasLength(allRuleDocs.length));
    });

    test('explain prints the documentation of a rule', () async {
      expect(
        await run(['explain', 'flutter_quality_lints/avoid_magic_numbers']),
        exitOk,
      );
      expect(out.toString(), startsWith('# avoid_magic_numbers\n'));
      expect(out.toString(), contains('**How to fix:**'));

      expect(await run(['explain', 'nope']), exitUsage);
      expect(await run(['explain']), exitUsage);
    });
  });

  group('agent', () {
    test('writes the skill', () async {
      expect(await run(['agent']), exitOk);
      final skill = Directory(
        p.join(project.path, '.claude', 'skills', 'flutter-quality-lints'),
      );
      expect(
        skill.listSync().map((file) => p.basename(file.path)),
        unorderedEquals(['SKILL.md', 'rules.md']),
      );
      expect(File(p.join(project.path, 'AGENTS.md')).existsSync(), isFalse);
    });

    test('writes AGENTS.md without losing existing content', () async {
      final agents = File(p.join(project.path, 'AGENTS.md'))
        ..writeAsStringSync('# Team rules\n');
      expect(
        await run([
          'agent',
          '--target',
          'all',
          '--skills-dir',
          '.agents/skills',
        ]),
        exitOk,
      );
      expect(agents.readAsStringSync(), startsWith('# Team rules\n'));
      expect(agents.readAsStringSync(), contains('flutter_quality_lints'));
      expect(
        File(
          p.join(
            project.path,
            '.agents',
            'skills',
            'flutter-quality-lints',
            'SKILL.md',
          ),
        ).existsSync(),
        isTrue,
      );
    });
  });

  test('--version prints the package version', () async {
    expect(await run(['--version']), exitOk);
    expect(out.toString(), startsWith('flutter_quality_lints '));
  });

  test('Report sorts findings by file and position', () {
    final report = Report([
      const Finding(
        rule: 'b',
        severity: Severity.info,
        file: 'b.dart',
        line: 1,
        column: 1,
        endLine: 1,
        endColumn: 2,
        message: '',
      ),
      const Finding(
        rule: 'a',
        severity: Severity.error,
        file: 'a.dart',
        line: 5,
        column: 1,
        endLine: 5,
        endColumn: 2,
        message: '',
      ),
      const Finding(
        rule: 'a',
        severity: Severity.info,
        file: 'a.dart',
        line: 2,
        column: 1,
        endLine: 2,
        endColumn: 2,
        message: '',
      ),
    ]);
    expect(report.findings.map((f) => '${f.file}:${f.line}'), [
      'a.dart:2',
      'a.dart:5',
      'b.dart:1',
    ]);
    expect(report.failsAt(Severity.error), isTrue);
    expect(report.count(Severity.info), 2);
  });
}
