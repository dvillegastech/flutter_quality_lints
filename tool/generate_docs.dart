// Regenerates the files derived from the rule catalog:
//
//     dart run tool/generate_docs.dart
//
// A test fails when they are out of date.
import 'dart:io';

import 'package:flutter_quality_lints/src/agent/agent_files.dart';

void main() {
  File('doc/rules.md')
    ..createSync(recursive: true)
    ..writeAsStringSync(buildRulesReference(title: 'Rules'));
  stdout.writeln('Wrote doc/rules.md');

  final readme = File('README.md');
  readme.writeAsStringSync(updateReadmeRules(readme.readAsStringSync()));
  stdout.writeln('Updated the rules table in README.md');
}
