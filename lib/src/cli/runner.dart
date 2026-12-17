import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../agent/agent_files.dart';
import '../catalog.dart';
import '../version.dart';
import 'baseline.dart';
import 'options_editor.dart';
import 'report.dart';

/// Runs `dart analyze` with [arguments] in [workingDirectory].
typedef AnalyzerProcess =
    Future<ProcessResult> Function(
      List<String> arguments,
      String workingDirectory,
    );

Future<ProcessResult> _runDartAnalyze(
  List<String> arguments,
  String workingDirectory,
) => Process.run(Platform.resolvedExecutable, [
  // Only for this run, and without touching the user's settings: the
  // analysis server can crash when it fails to send analytics, which happens
  // on CI runners and sandboxes without network access.
  '--suppress-analytics',
  'analyze',
  ...arguments,
], workingDirectory: workingDirectory);

/// Runs `git` with [arguments] in [workingDirectory].
typedef GitProcess =
    Future<ProcessResult> Function(
      List<String> arguments,
      String workingDirectory,
    );

Future<ProcessResult> _runGit(
  List<String> arguments,
  String workingDirectory,
) => Process.run('git', arguments, workingDirectory: workingDirectory);

/// Exit code for a successful run.
const int exitOk = 0;

/// Exit code when the analysis found issues at or above `--fail-on`.
const int exitIssuesFound = 1;

/// Exit code for wrong usage or a project that is not set up.
const int exitUsage = 2;

/// Where the CLI reads from and writes to. Replaceable in tests.
class CliEnvironment {
  CliEnvironment({
    StringSink? out,
    StringSink? err,
    String? directory,
    this.runAnalyzer = _runDartAnalyze,
    this.runGit = _runGit,
  }) : out = out ?? stdout,
       err = err ?? stderr,
       directory = directory ?? Directory.current.path;

  final StringSink out;
  final StringSink err;

  /// The root of the project the CLI operates on.
  final String directory;
  final AnalyzerProcess runAnalyzer;
  final GitProcess runGit;

  File file(String relativePath) => File(p.join(directory, relativePath));
}

/// Runs the command line tool and returns its exit code.
Future<int> runCli(
  List<String> arguments, {
  CliEnvironment? environment,
}) async {
  final env = environment ?? CliEnvironment();
  final runner =
      CommandRunner<int>(
          'flutter_quality_lints',
          'Flutter code quality rules for developers and their AI agents.',
        )
        ..argParser.addFlag(
          'version',
          negatable: false,
          help: 'Print the version of the tool.',
        )
        ..addCommand(_InitCommand(env))
        ..addCommand(_AnalyzeCommand(env))
        ..addCommand(_RulesCommand(env))
        ..addCommand(_ExplainCommand(env))
        ..addCommand(_AgentCommand(env));

  try {
    final results = runner.parse(arguments);
    if (results.flag('version')) {
      env.out.writeln('flutter_quality_lints $packageVersion');
      return exitOk;
    }
    return await runner.runCommand(results) ?? exitOk;
  } on UsageException catch (exception) {
    env.err.writeln(exception);
    return exitUsage;
  } on FormatException catch (exception) {
    env.err.writeln(exception.message);
    return exitUsage;
  }
}

class _InitCommand extends Command<int> {
  _InitCommand(this.env) {
    argParser
      ..addOption(
        'preset',
        abbr: 'p',
        defaultsTo: Preset.recommended.name,
        allowed: [for (final preset in Preset.values) preset.name],
        allowedHelp: {
          for (final preset in Preset.values) preset.name: preset.description,
        },
        help: 'The set of opt-in lints to enable.',
      )
      ..addOption(
        'path',
        help:
            'Load the plugin from a local checkout instead of pub.dev '
            '(for developing the plugin itself).',
      );
  }

  final CliEnvironment env;

  @override
  String get name => 'init';

  @override
  String get description =>
      'Enable the analyzer plugin in analysis_options.yaml.';

  @override
  Future<int> run() async {
    final preset = Preset.values.byName(argResults!.option('preset')!);
    final file = env.file('analysis_options.yaml');
    final existed = file.existsSync();
    final current = existed ? file.readAsStringSync() : '';
    final updated = enablePlugin(
      current,
      preset: preset,
      path: argResults!.option('path'),
    );
    file.writeAsStringSync(updated);

    env.out
      ..writeln(
        '${existed ? 'Updated' : 'Created'} analysis_options.yaml with the '
        '${preset.name} preset (${preset.lints.length} lints plus the '
        'always-on warnings).',
      )
      ..writeln()
      ..writeln('Next steps:')
      ..writeln('  1. Restart the Dart analysis server in your IDE.')
      ..writeln('  2. Run: dart run flutter_quality_lints analyze')
      ..writeln(
        '  3. Using an AI coding agent? Run: '
        'dart run flutter_quality_lints agent',
      );
    return exitOk;
  }
}

class _AnalyzeCommand extends Command<int> {
  _AnalyzeCommand(this.env) {
    argParser
      ..addOption(
        'format',
        abbr: 'f',
        defaultsTo: 'text',
        allowed: ['text', 'json', 'markdown'],
        allowedHelp: {
          'text': 'Readable report for the terminal.',
          'json':
              'Findings plus the rationale and fix recipe of each violated '
              'rule. Meant for AI agents and scripts.',
          'markdown': 'Report for pull request comments.',
        },
        help: 'The output format.',
      )
      ..addOption(
        'fail-on',
        defaultsTo: 'warning',
        allowed: ['info', 'warning', 'error', 'never'],
        help:
            'The lowest severity that makes the command exit with code '
            '$exitIssuesFound.',
      )
      ..addMultiOption(
        'rule',
        abbr: 'r',
        help: 'Only report this rule. Can be passed several times.',
      )
      ..addFlag(
        'all',
        negatable: false,
        help:
            'Also include the diagnostics of the Dart analyzer and of other '
            'lint packages.',
      )
      ..addFlag(
        'changed',
        negatable: false,
        help:
            'Only analyze the Dart files that changed in git since --base, '
            'including uncommitted and untracked files.',
      )
      ..addOption(
        'base',
        defaultsTo: 'HEAD',
        valueHelp: 'git ref',
        help:
            'The commit or branch --changed compares with. Use the target '
            'branch (for example origin/main) in pull requests.',
      )
      ..addFlag(
        'baseline',
        defaultsTo: true,
        help:
            'Hide the findings recorded in the baseline file, if there is '
            'one. Use --no-baseline to see everything.',
      )
      ..addOption(
        'baseline-file',
        defaultsTo: defaultBaselineFile,
        valueHelp: 'path',
        help: 'The baseline file.',
      )
      ..addFlag(
        'update-baseline',
        negatable: false,
        help:
            'Record the current findings in the baseline file, so that only '
            'new ones are reported from now on.',
      );
  }

  final CliEnvironment env;

  @override
  String get name => 'analyze';

  @override
  String get description =>
      'Analyze the project and report the findings of the plugin.';

  @override
  String get invocation => '${super.invocation} [<directory or file>...]';

  @override
  Future<int> run() async {
    final args = argResults!;
    final includeAll = args.flag('all');
    final rules = args.multiOption('rule').toSet();
    for (final rule in rules) {
      if (ruleDocFor(rule) == null && !includeAll) {
        usageException('Unknown rule "$rule". Run the "rules" command.');
      }
    }

    final options = env.file('analysis_options.yaml');
    final enabled =
        options.existsSync() && isPluginEnabled(options.readAsStringSync());
    if (!enabled && !includeAll) {
      env.err.writeln(
        'The flutter_quality_lints plugin is not enabled in '
        '${p.join(env.directory, 'analysis_options.yaml')}.\n'
        'Run "dart run flutter_quality_lints init" first.',
      );
      return exitUsage;
    }

    final format = args.option('format');
    final updateBaseline = args.flag('update-baseline');
    var paths = args.rest;
    if (updateBaseline &&
        (paths.isNotEmpty || rules.isNotEmpty || args.flag('changed'))) {
      usageException(
        '--update-baseline records the whole project: it cannot be combined '
        'with paths, --rule or --changed.',
      );
    }
    if (args.flag('changed')) {
      if (paths.isNotEmpty) {
        usageException('Pass either paths or --changed, not both.');
      }
      paths = await _changedFiles(args.option('base')!);
      if (paths.isEmpty) {
        env.out.write(switch (format) {
          'json' => '${Report(const []).toJsonString()}\n',
          _ => 'No changed Dart files.\n',
        });
        return exitOk;
      }
    }
    final analyzerArguments = ['--format=json', ...paths];
    var result = await env.runAnalyzer(analyzerArguments, env.directory);
    if (!(result.stdout as String).contains('{')) {
      // The analysis server occasionally dies on start-up (for example when
      // it can't reach the network); a second attempt usually succeeds.
      result = await env.runAnalyzer(analyzerArguments, env.directory);
    }
    final output = result.stdout as String;
    if (!output.contains('{')) {
      final details = [
        (result.stderr as String).trim(),
        output.trim(),
      ].where((text) => text.isNotEmpty).join('\n');
      env.err
        ..writeln('dart analyze failed (exit code ${result.exitCode}).')
        ..writeln(details);
      if (format == 'json') {
        // Keep stdout parseable so scripts and agents can tell a failed run
        // from a clean one.
        env.out.writeln(
          jsonEncode({
            'tool': 'flutter_quality_lints',
            'version': packageVersion,
            'error': 'dart analyze failed (exit code ${result.exitCode}).',
            'details': details,
          }),
        );
      }
      return exitUsage;
    }

    var report = Report.fromAnalyzerOutput(
      output,
      root: env.directory,
      includeAll: includeAll,
      onlyRules: rules,
    );

    final baselineFile = env.file(args.option('baseline-file')!);
    if (updateBaseline) {
      final baseline = Baseline.fromReport(report, root: env.directory);
      baselineFile.writeAsStringSync(baseline.toJsonString());
      env.out.writeln(
        'Recorded ${baseline.size} findings in '
        '${p.relative(baselineFile.path, from: env.directory)}. They are '
        'hidden from now on; commit the file so the whole team and CI share '
        'it.',
      );
      return exitOk;
    }
    if (args.flag('baseline') && baselineFile.existsSync()) {
      report = Baseline.parse(
        baselineFile.readAsStringSync(),
      ).apply(report, root: env.directory);
    }
    env.out.write(switch (format) {
      'json' => '${report.toJsonString()}\n',
      'markdown' => report.toMarkdown(),
      _ => report.toText(),
    });

    final failOn = args.option('fail-on')!;
    if (failOn == 'never') return exitOk;
    return report.failsAt(Severity.values.byName(failOn))
        ? exitIssuesFound
        : exitOk;
  }

  /// The Dart files that differ from [base] in git, relative to the project.
  Future<List<String>> _changedFiles(String base) async {
    Future<List<String>> git(List<String> arguments) async {
      final result = await env.runGit(arguments, env.directory);
      if (result.exitCode != 0) {
        usageException(
          '--changed needs a git repository and a valid --base '
          '(git ${arguments.join(' ')} failed: '
          '${(result.stderr as String).trim()}).',
        );
      }
      return const LineSplitter()
          .convert(result.stdout as String)
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
    }

    // Compare with the point where the current branch left `base`, so that
    // commits that landed on the base branch afterwards don't count.
    final mergeBase = (await git(['merge-base', base, 'HEAD'])).firstOrNull;
    final changed = await git([
      'diff',
      '--name-only',
      '--relative',
      '--diff-filter=ACMR',
      mergeBase ?? base,
      '--',
      '*.dart',
    ]);
    final untracked = await git([
      'ls-files',
      '--others',
      '--exclude-standard',
      '--',
      '*.dart',
    ]);
    return {
      ...changed,
      ...untracked,
    }.where((path) => env.file(path).existsSync()).toList()..sort();
  }
}

class _RulesCommand extends Command<int> {
  _RulesCommand(this.env) {
    argParser.addOption(
      'format',
      abbr: 'f',
      defaultsTo: 'text',
      allowed: ['text', 'json', 'markdown'],
      help: 'The output format.',
    );
  }

  final CliEnvironment env;

  @override
  String get name => 'rules';

  @override
  String get description => 'List the rules of the plugin.';

  @override
  Future<int> run() async {
    switch (argResults!.option('format')) {
      case 'json':
        env.out.writeln(
          const JsonEncoder.withIndent(
            '  ',
          ).convert([for (final doc in allRuleDocs) doc.toJson()]),
        );
      case 'markdown':
        env.out.write(buildRulesReference());
      default:
        final width = allRuleDocs
            .map((doc) => doc.name.length)
            .reduce((a, b) => a > b ? a : b);
        for (final doc in allRuleDocs) {
          final kind = doc.enabledByDefault ? 'warning' : 'lint';
          env.out.writeln(
            '${doc.name.padRight(width)}  ${kind.padRight(7)}  ${doc.summary}',
          );
        }
    }
    return exitOk;
  }
}

class _ExplainCommand extends Command<int> {
  _ExplainCommand(this.env);

  final CliEnvironment env;

  @override
  String get name => 'explain';

  @override
  String get description =>
      'Show why a rule exists, an example and how to fix a violation.';

  @override
  String get invocation => '${super.invocation} <rule>';

  @override
  Future<int> run() async {
    final rest = argResults!.rest;
    if (rest.length != 1) usageException('Pass the name of one rule.');
    // Accept the name as it appears in ignore comments too.
    final name = rest.single.replaceFirst('$pluginName/', '');
    final doc = ruleDocFor(name);
    if (doc == null) {
      usageException('Unknown rule "$name". Run the "rules" command.');
    }
    env.out.write(ruleToMarkdown(doc));
    return exitOk;
  }
}

class _AgentCommand extends Command<int> {
  _AgentCommand(this.env) {
    argParser
      ..addOption(
        'target',
        abbr: 't',
        defaultsTo: 'skill',
        allowed: ['skill', 'agents-md', 'all'],
        allowedHelp: {
          'skill':
              'An Agent Skill (SKILL.md plus rule reference), loaded on '
              'demand by Claude Code and other agents that support skills.',
          'agents-md':
              'A section in AGENTS.md, read by Codex, Cursor, Gemini CLI, '
              'Copilot and others.',
          'all': 'Both.',
        },
        help: 'What to generate.',
      )
      ..addOption(
        'skills-dir',
        defaultsTo: p.join('.claude', 'skills'),
        help: 'The directory where the agent looks for skills.',
      );
  }

  final CliEnvironment env;

  @override
  String get name => 'agent';

  @override
  String get description =>
      'Teach your AI coding agent to find and fix the findings of the '
      'plugin.';

  @override
  Future<int> run() async {
    final target = argResults!.option('target')!;

    if (target != 'agents-md') {
      final directory = Directory(
        p.join(env.directory, argResults!.option('skills-dir')!, skillName),
      )..createSync(recursive: true);
      File(p.join(directory.path, 'SKILL.md')).writeAsStringSync(buildSkill());
      File(
        p.join(directory.path, 'rules.md'),
      ).writeAsStringSync(buildRulesReference());
      env.out.writeln(
        'Wrote the agent skill to '
        '${p.relative(directory.path, from: env.directory)}/.',
      );
    }

    if (target != 'skill') {
      final file = env.file('AGENTS.md');
      final existing = file.existsSync() ? file.readAsStringSync() : '';
      file.writeAsStringSync(upsertAgentsBlock(existing));
      env.out.writeln(
        '${existing.isEmpty ? 'Created' : 'Updated'} AGENTS.md with the '
        'flutter_quality_lints section.',
      );
    }

    env.out.writeln(
      'Commit the generated files so the whole team (and CI agents) get the '
      'same instructions. Re-run this command after upgrading the package.',
    );
    return exitOk;
  }
}
