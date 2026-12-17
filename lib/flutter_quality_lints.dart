/// Metadata about the rules of the `flutter_quality_lints` analyzer plugin.
///
/// The rules themselves run inside the Dart analysis server (see the README
/// for how to enable them). This library exposes the rule catalog so that
/// tools — CI scripts, dashboards, AI agents — can list the rules, their
/// rationale and how to fix a violation.
library;

export 'src/catalog.dart'
    show Preset, RuleEntry, allRuleDocs, allRules, ruleDocFor;
export 'src/rule_doc.dart';
