// Checks that the playground app in `example/` still triggers every rule:
//
//     dart run tool/verify_example.dart
//
// Run `flutter pub get` in `example/` first.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_quality_lints/flutter_quality_lints.dart';
import 'package:flutter_quality_lints/src/cli/runner.dart';
import 'package:path/path.dart' as p;

Future<void> main() async {
  final out = StringBuffer();
  final code = await runCli([
    'analyze',
    '--format',
    'json',
    '--fail-on',
    'never',
    '--no-baseline',
  ], environment: CliEnvironment(out: out, directory: p.absolute('example')));
  if (code != exitOk) {
    stderr.writeln('The analysis of example/ failed.');
    exitCode = 1;
    return;
  }

  final report = jsonDecode(out.toString()) as Map<String, Object?>;
  final findings = (report['findings']! as List<Object?>)
      .cast<Map<String, Object?>>();
  final filesByRule = <String, Set<String>>{};
  for (final finding in findings) {
    filesByRule
        .putIfAbsent(finding['rule']! as String, () => {})
        .add(p.basename(finding['file']! as String));
  }

  final missing = <String>[];
  for (final doc in allRuleDocs) {
    final files = filesByRule[doc.name];
    if (files == null) {
      missing.add(doc.name);
      continue;
    }
    stdout.writeln('${doc.name.padRight(36)} ${files.join(', ')}');
  }
  stdout.writeln(
    '\n${findings.length} findings, '
    '${filesByRule.length}/${allRuleDocs.length} rules.',
  );
  if (missing.isNotEmpty) {
    stderr.writeln('Rules without a finding in example/: $missing');
    exitCode = 1;
  }
}
