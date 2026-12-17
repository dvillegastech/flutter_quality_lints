import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'report.dart';

/// The default name of the baseline file, at the root of the project.
const String defaultBaselineFile = 'flutter_quality_lints_baseline.json';

/// A snapshot of the findings a project had when it adopted the plugin.
///
/// Applying a baseline to a report hides those findings, so only the ones
/// introduced afterwards are reported and old code can be cleaned up at its
/// own pace.
///
/// A finding is identified by its file, its rule and the text of the line it
/// is on, not by its line number, so adding or removing code elsewhere in the
/// file does not bring a known finding back.
class Baseline {
  Baseline(this._known);

  /// Creates a baseline that contains every finding of [report].
  factory Baseline.fromReport(Report report, {required String root}) {
    final lines = _LineReader(root);
    final known = <String, Map<String, int>>{};
    for (final finding in report.findings) {
      known
          .putIfAbsent(finding.file, () => {})
          .update(
            _keyOf(finding, lines),
            (count) => count + 1,
            ifAbsent: () => 1,
          );
    }
    return Baseline(known);
  }

  /// Parses the content of a baseline file.
  factory Baseline.parse(String content) {
    final Object? json;
    try {
      json = jsonDecode(content);
    } on FormatException {
      throw const FormatException('The baseline file is not valid JSON.');
    }
    final findings = json is Map<String, Object?> ? json['findings'] : null;
    if (findings is! Map<String, Object?>) {
      throw const FormatException(
        'The baseline file has no "findings" map. Re-create it with '
        '--update-baseline.',
      );
    }
    return Baseline({
      for (final MapEntry(key: file, value: keys) in findings.entries)
        if (keys is Map<String, Object?>)
          file: {
            for (final MapEntry(:key, :value) in keys.entries)
              if (value is int) key: value,
          },
    });
  }

  /// The known findings: file → (rule and line fingerprint → occurrences).
  final Map<String, Map<String, int>> _known;

  /// The number of findings in the baseline.
  int get size => _known.values
      .expand((keys) => keys.values)
      .fold(0, (total, count) => total + count);

  /// Returns [report] without the findings of this baseline.
  Report apply(Report report, {required String root}) {
    final lines = _LineReader(root);
    final remaining = {
      for (final MapEntry(:key, :value) in _known.entries) key: {...value},
    };
    final fresh = <Finding>[];
    for (final finding in report.findings) {
      final keys = remaining[finding.file];
      final key = _keyOf(finding, lines);
      final left = keys?[key] ?? 0;
      if (left > 0) {
        keys![key] = left - 1;
      } else {
        fresh.add(finding);
      }
    }
    return Report(fresh, baselined: report.findings.length - fresh.length);
  }

  /// The content of the baseline file. Sorted so that it diffs well.
  String toJsonString() {
    final files = _known.keys.toList()..sort();
    return '${const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'findings': {for (final file in files) p.posix.joinAll(p.split(file)): Map.fromEntries(_known[file]!.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))},
    })}\n';
  }

  static String _keyOf(Finding finding, _LineReader lines) {
    final text = lines.line(finding.file, finding.line).trim();
    return '${finding.rule}:${_fnv1a(text).toRadixString(16).padLeft(8, '0')}';
  }

  /// 32-bit FNV-1a: small, stable across platforms and Dart versions.
  static int _fnv1a(String text) {
    var hash = 0x811c9dc5;
    for (final unit in utf8.encode(text)) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash;
  }
}

/// Reads lines of source files, keeping the last files in memory.
class _LineReader {
  _LineReader(this.root);

  final String root;
  final Map<String, List<String>> _files = {};

  String line(String file, int number) {
    final lines = _files.putIfAbsent(file, () {
      try {
        return File(p.join(root, file)).readAsLinesSync();
      } on FileSystemException {
        return const [];
      }
    });
    return number >= 1 && number <= lines.length ? lines[number - 1] : '';
  }
}
