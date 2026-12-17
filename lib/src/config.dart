import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:yaml/yaml.dart';

/// The name of the top-level section of `analysis_options.yaml` that holds
/// the options of the rules.
const String configSection = 'flutter_quality_lints';

/// The options of the rules that have thresholds.
///
/// They are read from the `flutter_quality_lints` section of the nearest
/// `analysis_options.yaml` that has one:
///
/// ```yaml
/// flutter_quality_lints:
///   avoid_long_methods:
///     max_lines: 80
///     max_build_lines: 120
///   avoid_nested_conditionals:
///     max_depth: 4
///   prefer_early_return:
///     min_statements: 4
///   avoid_magic_numbers:
///     allowed: [0, 1, 2, 24, 60]
///   enforce_layer_dependencies:
///     presentation: [presentation, ui, views]
///     domain: [domain]
///     data: [data, infrastructure]
/// ```
class QualityConfig {
  const QualityConfig({
    this.maxMethodLines = 60,
    this.maxBuildLines = 100,
    this.maxNestingDepth = 3,
    this.minEarlyReturnStatements = 3,
    this.allowedNumbers = defaultAllowedNumbers,
    this.presentationFolders = const {'presentation', 'ui'},
    this.domainFolders = const {'domain'},
    this.dataFolders = const {'data', 'infrastructure'},
  });

  /// Parses the content of an `analysis_options.yaml` file. Missing or
  /// malformed options fall back to their defaults, so a typo never breaks
  /// the analysis.
  factory QualityConfig.parse(String yaml) {
    Object? document;
    try {
      document = loadYaml(yaml);
    } on YamlException {
      return defaults;
    }
    final section = document is YamlMap ? document[configSection] : null;
    if (section is! YamlMap) return defaults;

    YamlMap? rule(String name) {
      final value = section[name];
      return value is YamlMap ? value : null;
    }

    int positive(YamlMap? options, String key, int fallback) {
      final value = options?[key];
      return value is int && value > 0 ? value : fallback;
    }

    Set<String> folders(YamlMap? options, String key, Set<String> fallback) {
      final value = options?[key];
      if (value is! YamlList) return fallback;
      final names = value.whereType<String>().toSet();
      return names.isEmpty ? fallback : names;
    }

    final longMethods = rule('avoid_long_methods');
    final layers = rule('enforce_layer_dependencies');
    final allowed = rule('avoid_magic_numbers')?['allowed'];

    return QualityConfig(
      maxMethodLines: positive(
        longMethods,
        'max_lines',
        defaults.maxMethodLines,
      ),
      maxBuildLines: positive(
        longMethods,
        'max_build_lines',
        defaults.maxBuildLines,
      ),
      maxNestingDepth: positive(
        rule('avoid_nested_conditionals'),
        'max_depth',
        defaults.maxNestingDepth,
      ),
      minEarlyReturnStatements: positive(
        rule('prefer_early_return'),
        'min_statements',
        defaults.minEarlyReturnStatements,
      ),
      allowedNumbers: allowed is YamlList
          ? allowed.whereType<num>().toList()
          : defaults.allowedNumbers,
      presentationFolders: folders(
        layers,
        'presentation',
        defaults.presentationFolders,
      ),
      domainFolders: folders(layers, 'domain', defaults.domainFolders),
      dataFolders: folders(layers, 'data', defaults.dataFolders),
    );
  }

  /// The configuration that applies to the library analyzed in [context].
  factory QualityConfig.of(RuleContext context) {
    try {
      return _lookUp(context.definingUnit.file.parent);
    } on Object {
      // Reading the configuration must never fail the analysis.
      return defaults;
    }
  }

  static const QualityConfig defaults = QualityConfig();

  static const List<num> defaultAllowedNumbers = [0, 1, 2, 10, 100, 1000, 0.5];

  /// The maximum number of lines of a function body.
  final int maxMethodLines;

  /// The maximum number of lines of a widget `build` method.
  final int maxBuildLines;

  /// The deepest allowed level of `if` nesting.
  final int maxNestingDepth;

  /// The number of statements from which wrapping a whole function body in
  /// an `if` is reported.
  final int minEarlyReturnStatements;

  /// The numbers that can be used in logic without a name.
  final List<num> allowedNumbers;

  /// The folder names that identify each architecture layer.
  final Set<String> presentationFolders;
  final Set<String> domainFolders;
  final Set<String> dataFolders;

  static final Map<String, _CachedConfig> _cache = {};

  static QualityConfig _lookUp(Folder start) {
    for (Folder? folder = start; folder != null; folder = _parentOf(folder)) {
      final provider = folder.provider;
      final file = provider.getFile(
        provider.pathContext.join(folder.path, 'analysis_options.yaml'),
      );
      if (!file.exists) continue;

      // The file is small and read from the OS cache; only parsing is worth
      // skipping, so the cache is keyed by content and can never be stale.
      final content = file.readAsStringSync();
      var cached = _cache[file.path];
      if (cached == null || cached.content != content) {
        cached = _CachedConfig(
          content,
          _hasSection(content) ? QualityConfig.parse(content) : null,
        );
        _cache[file.path] = cached;
      }
      // Options files without the section don't stop the search: the section
      // can live in a parent folder, such as a workspace root.
      final config = cached.config;
      if (config != null) return config;
    }
    return defaults;
  }

  static bool _hasSection(String content) {
    if (!content.contains(configSection)) return false;
    try {
      final document = loadYaml(content);
      return document is YamlMap && document.containsKey(configSection);
    } on YamlException {
      return false;
    }
  }

  static Folder? _parentOf(Folder folder) {
    final parent = folder.parent;
    return parent.path == folder.path ? null : parent;
  }
}

class _CachedConfig {
  const _CachedConfig(this.content, this.config);

  /// The content of the options file the configuration was parsed from.
  final String content;

  /// The parsed configuration, or `null` when the file has no section.
  final QualityConfig? config;
}
