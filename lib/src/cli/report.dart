import 'dart:convert';

import 'package:path/path.dart' as p;

import '../catalog.dart';
import '../rule_doc.dart';
import '../version.dart';

/// The severity of a finding, ordered from least to most severe.
enum Severity {
  info,
  warning,
  error;

  static Severity parse(String value) => switch (value.toUpperCase()) {
    'ERROR' => error,
    'WARNING' => warning,
    _ => info,
  };
}

/// A diagnostic reported by the analyzer.
class Finding {
  const Finding({
    required this.rule,
    required this.severity,
    required this.file,
    required this.line,
    required this.column,
    required this.endLine,
    required this.endColumn,
    required this.message,
    this.correction,
  });

  /// The diagnostic code, such as `avoid_hardcoded_secrets`.
  final String rule;
  final Severity severity;

  /// The path of the file, relative to the analyzed directory.
  final String file;
  final int line;
  final int column;
  final int endLine;
  final int endColumn;
  final String message;
  final String? correction;

  /// The documentation of the rule, when it is one of this package.
  RuleDoc? get doc => ruleDocFor(rule);

  Map<String, Object?> toJson() => {
    'rule': rule,
    'category': ?doc?.category.name,
    'severity': severity.name,
    'file': file,
    'line': line,
    'column': column,
    'endLine': endLine,
    'endColumn': endColumn,
    'message': message,
    'correction': ?correction,
    'hasQuickFix': doc?.hasQuickFix ?? false,
  };
}

/// The result of analyzing a project.
class Report {
  Report(List<Finding> findings, {this.baselined = 0})
    : findings = _sorted(findings);

  /// The number of known findings hidden by the baseline.
  final int baselined;

  static List<Finding> _sorted(List<Finding> findings) {
    final sorted = [...findings]
      ..sort((a, b) {
        final byFile = a.file.compareTo(b.file);
        if (byFile != 0) return byFile;
        final byLine = a.line.compareTo(b.line);
        return byLine != 0 ? byLine : a.column.compareTo(b.column);
      });
    return List.unmodifiable(sorted);
  }

  /// Builds a report from the output of `dart analyze --format=json`.
  ///
  /// Paths are made relative to [root]. Unless [includeAll] is set, only
  /// diagnostics of this package's rules are kept, optionally narrowed down
  /// to [onlyRules].
  factory Report.fromAnalyzerOutput(
    String output, {
    required String root,
    bool includeAll = false,
    Set<String> onlyRules = const {},
  }) {
    final start = output.indexOf('{');
    if (start < 0) {
      throw const FormatException('The analyzer did not produce JSON output.');
    }
    final json = jsonDecode(output.substring(start)) as Map<String, Object?>;
    final diagnostics = (json['diagnostics'] as List<Object?>? ?? const [])
        .cast<Map<String, Object?>>();

    final findings = <Finding>[];
    for (final diagnostic in diagnostics) {
      final rule = diagnostic['code'] as String;
      if (!includeAll && ruleDocFor(rule) == null) continue;
      if (onlyRules.isNotEmpty && !onlyRules.contains(rule)) continue;

      final location = diagnostic['location'] as Map<String, Object?>;
      final range = location['range'] as Map<String, Object?>;
      final start = range['start'] as Map<String, Object?>;
      final end = range['end'] as Map<String, Object?>;
      final file = location['file'] as String;
      findings.add(
        Finding(
          rule: rule,
          severity: Severity.parse(diagnostic['severity'] as String),
          file: p.isWithin(root, file) ? p.relative(file, from: root) : file,
          line: start['line'] as int,
          column: start['column'] as int,
          endLine: end['line'] as int,
          endColumn: end['column'] as int,
          message: diagnostic['problemMessage'] as String,
          correction: diagnostic['correctionMessage'] as String?,
        ),
      );
    }
    return Report(findings);
  }

  final List<Finding> findings;

  bool get isClean => findings.isEmpty;

  int count(Severity severity) =>
      findings.where((finding) => finding.severity == severity).length;

  /// Whether any finding is at least as severe as [threshold].
  bool failsAt(Severity threshold) =>
      findings.any((finding) => finding.severity.index >= threshold.index);

  /// The number of findings per rule, most frequent first.
  Map<String, int> get countByRule {
    final counts = <String, int>{};
    for (final finding in findings) {
      counts.update(finding.rule, (count) => count + 1, ifAbsent: () => 1);
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted);
  }

  /// The documentation of the package rules that have findings.
  List<RuleDoc> get violatedRules => [
    for (final rule in countByRule.keys) ?ruleDocFor(rule),
  ];

  /// A machine readable report.
  ///
  /// Besides the findings it embeds, for every violated rule, why it matters
  /// and how to fix it, so that a coding agent can act on the report without
  /// another lookup.
  String toJsonString() => const JsonEncoder.withIndent('  ').convert({
    'tool': 'flutter_quality_lints',
    'version': packageVersion,
    'summary': {
      'total': findings.length,
      'errors': count(Severity.error),
      'warnings': count(Severity.warning),
      'infos': count(Severity.info),
      'files': findings.map((finding) => finding.file).toSet().length,
      'byRule': countByRule,
      'baselined': baselined,
    },
    'findings': [for (final finding in findings) finding.toJson()],
    'rules': {
      for (final doc in violatedRules)
        doc.name: {
          'summary': doc.summary,
          'rationale': doc.rationale,
          'howToFix': doc.howToFix,
          'bad': doc.bad,
          'good': doc.good,
        },
    },
  });

  /// A report for terminals.
  String toText() {
    if (isClean) return 'No issues found.$_baselineNote\n';
    final locationWidth = findings
        .map((finding) => '${finding.line}:${finding.column}'.length)
        .reduce((a, b) => a > b ? a : b);
    final buffer = StringBuffer();
    String? currentFile;
    for (final finding in findings) {
      if (finding.file != currentFile) {
        if (currentFile != null) buffer.writeln();
        currentFile = finding.file;
        buffer.writeln(currentFile);
      }
      final location = '${finding.line}:${finding.column}';
      buffer.writeln(
        '  ${location.padRight(locationWidth)}  '
        '${finding.severity.name.padRight(7)}  ${finding.message}  '
        '(${finding.rule})',
      );
    }
    buffer
      ..writeln()
      ..writeln(_summaryLine())
      ..writeln(
        'Run "flutter_quality_lints explain <rule>" to see how to fix a '
        'rule, or use "--format json" to hand the report to an AI agent.',
      );
    return buffer.toString();
  }

  /// A report for pull request comments and chat.
  String toMarkdown() {
    if (isClean) return 'No issues found.$_baselineNote\n';
    final buffer = StringBuffer()
      ..writeln('## Flutter Quality Lints')
      ..writeln()
      ..writeln(_summaryLine())
      ..writeln()
      ..writeln('| Location | Severity | Rule | Problem |')
      ..writeln('| --- | --- | --- | --- |');
    for (final finding in findings) {
      buffer.writeln(
        '| `${finding.file}:${finding.line}` | ${finding.severity.name} | '
        '`${finding.rule}` | ${finding.message.replaceAll('|', r'\|')} |',
      );
    }
    for (final doc in violatedRules) {
      buffer
        ..writeln()
        ..writeln('### `${doc.name}` (${countByRule[doc.name]})')
        ..writeln()
        ..writeln(doc.rationale)
        ..writeln()
        ..writeln('**How to fix:** ${doc.howToFix}');
    }
    return buffer.toString();
  }

  String _summaryLine() {
    final files = findings.map((finding) => finding.file).toSet().length;
    final parts = [
      if (count(Severity.error) > 0) '${count(Severity.error)} errors',
      '${count(Severity.warning)} warnings',
      '${count(Severity.info)} infos',
    ];
    return '${findings.length} issues (${parts.join(', ')}) in $files '
        '${files == 1 ? 'file' : 'files'}.$_baselineNote';
  }

  String get _baselineNote => baselined == 0
      ? ''
      : ' ($baselined known ${baselined == 1 ? 'finding' : 'findings'} '
            'hidden by the baseline.)';
}
