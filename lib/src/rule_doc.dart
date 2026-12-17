/// The area of code quality a rule belongs to.
enum RuleCategory {
  flutter('Flutter lifecycle & performance'),
  security('Security'),
  architecture('Architecture'),
  accessibility('Accessibility'),
  maintainability('Maintainability');

  const RuleCategory(this.label);

  /// Human readable name of the category.
  final String label;
}

/// Documentation for a rule.
///
/// This is the single source of truth for everything that describes a rule
/// outside of the analyzer: the README table, the `explain` CLI command, the
/// JSON report consumed by AI agents and the generated agent skill.
class RuleDoc {
  const RuleDoc({
    required this.name,
    required this.category,
    required this.summary,
    required this.rationale,
    required this.bad,
    required this.good,
    required this.howToFix,
    this.enabledByDefault = false,
    this.hasQuickFix = false,
  });

  /// The diagnostic name, as used in `analysis_options.yaml` and in
  /// `// ignore: flutter_quality_lints/<name>` comments.
  final String name;

  final RuleCategory category;

  /// One sentence describing what the rule reports.
  final String summary;

  /// Why the reported pattern is a problem.
  final String rationale;

  /// A minimal example that triggers the rule.
  final String bad;

  /// The same example, fixed.
  final String good;

  /// Step by step instructions for fixing a violation. Written so that both a
  /// developer and a coding agent can follow them without further context.
  final String howToFix;

  /// Whether the rule is registered as a warning (on by default) rather than
  /// as an opt-in lint.
  final bool enabledByDefault;

  /// Whether the plugin offers an IDE quick fix for the rule.
  final bool hasQuickFix;

  Map<String, Object?> toJson() => {
    'name': name,
    'category': category.name,
    'summary': summary,
    'rationale': rationale,
    'howToFix': howToFix,
    'bad': bad,
    'good': good,
    'enabledByDefault': enabledByDefault,
    'hasQuickFix': hasQuickFix,
  };
}
