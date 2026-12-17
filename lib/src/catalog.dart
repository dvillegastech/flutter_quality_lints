import 'package:analyzer/analysis_rule/analysis_rule.dart';

import 'rule_doc.dart';
import 'rules/avoid_async_lifecycle_methods.dart';
import 'rules/avoid_flutter_imports_in_domain.dart';
import 'rules/avoid_global_key_in_build.dart';
import 'rules/avoid_hardcoded_secrets.dart';
import 'rules/avoid_inline_future_in_builder.dart';
import 'rules/avoid_insecure_http.dart';
import 'rules/avoid_logging_sensitive_data.dart';
import 'rules/avoid_long_methods.dart';
import 'rules/avoid_magic_numbers.dart';
import 'rules/avoid_nested_conditionals.dart';
import 'rules/avoid_set_state_after_await.dart';
import 'rules/avoid_shrink_wrap_in_lists.dart';
import 'rules/avoid_undisposed_controllers.dart';
import 'rules/avoid_widget_helper_methods.dart';
import 'rules/enforce_layer_dependencies.dart';
import 'rules/prefer_early_return.dart';
import 'rules/prefer_media_query_aspect_methods.dart';
import 'rules/prefer_single_widget_per_file.dart';
import 'rules/prefer_slivers_over_columns.dart';
import 'rules/prefer_stateless_widgets.dart';
import 'rules/require_icon_button_tooltip.dart';
import 'rules/require_image_semantic_label.dart';

/// A rule of the plugin: its documentation and a factory for the analyzer
/// rule that implements it.
class RuleEntry {
  const RuleEntry(this.doc, this.create);

  final RuleDoc doc;

  /// Creates a new instance of the rule.
  final AnalysisRule Function() create;

  String get name => doc.name;
}

/// Every rule shipped by the package.
final List<RuleEntry> allRules = List.unmodifiable([
  // Flutter lifecycle & performance.
  RuleEntry(AvoidSetStateAfterAwait.doc, AvoidSetStateAfterAwait.new),
  RuleEntry(AvoidUndisposedControllers.doc, AvoidUndisposedControllers.new),
  RuleEntry(AvoidAsyncLifecycleMethods.doc, AvoidAsyncLifecycleMethods.new),
  RuleEntry(AvoidInlineFutureInBuilder.doc, AvoidInlineFutureInBuilder.new),
  RuleEntry(AvoidGlobalKeyInBuild.doc, AvoidGlobalKeyInBuild.new),
  RuleEntry(
    PreferMediaQueryAspectMethods.doc,
    PreferMediaQueryAspectMethods.new,
  ),
  RuleEntry(PreferStatelessWidgets.doc, PreferStatelessWidgets.new),
  RuleEntry(AvoidWidgetHelperMethods.doc, AvoidWidgetHelperMethods.new),
  RuleEntry(PreferSliversOverColumns.doc, PreferSliversOverColumns.new),
  RuleEntry(AvoidShrinkWrapInLists.doc, AvoidShrinkWrapInLists.new),
  // Security.
  RuleEntry(AvoidHardcodedSecrets.doc, AvoidHardcodedSecrets.new),
  RuleEntry(AvoidLoggingSensitiveData.doc, AvoidLoggingSensitiveData.new),
  RuleEntry(AvoidInsecureHttp.doc, AvoidInsecureHttp.new),
  // Architecture.
  RuleEntry(EnforceLayerDependencies.doc, EnforceLayerDependencies.new),
  RuleEntry(AvoidFlutterImportsInDomain.doc, AvoidFlutterImportsInDomain.new),
  // Accessibility.
  RuleEntry(RequireIconButtonTooltip.doc, RequireIconButtonTooltip.new),
  RuleEntry(RequireImageSemanticLabel.doc, RequireImageSemanticLabel.new),
  // Maintainability.
  RuleEntry(AvoidLongMethods.doc, AvoidLongMethods.new),
  RuleEntry(AvoidNestedConditionals.doc, AvoidNestedConditionals.new),
  RuleEntry(PreferEarlyReturn.doc, PreferEarlyReturn.new),
  RuleEntry(AvoidMagicNumbers.doc, AvoidMagicNumbers.new),
  RuleEntry(PreferSingleWidgetPerFile.doc, PreferSingleWidgetPerFile.new),
]);

/// The documentation of every rule, in catalog order.
List<RuleDoc> get allRuleDocs => [for (final rule in allRules) rule.doc];

/// The documentation of the rule called [name], or `null` if there is none.
RuleDoc? ruleDocFor(String name) {
  for (final rule in allRules) {
    if (rule.name == name) return rule.doc;
  }
  return null;
}

/// A named selection of opt-in rules.
///
/// Rules with [RuleDoc.enabledByDefault] are warnings and are always on, so
/// they are not listed in presets.
enum Preset {
  /// Only the warnings that are always on.
  minimal(
    'Only the always-on warnings (lifecycle bugs and leaked secrets).',
    {},
  ),

  /// The rules that are worth enabling in any Flutter app.
  recommended('Warnings plus the lints with a low false positive rate.', {
    'prefer_media_query_aspect_methods',
    'prefer_stateless_widgets',
    'prefer_slivers_over_columns',
    'avoid_logging_sensitive_data',
    'avoid_insecure_http',
    'enforce_layer_dependencies',
    'require_icon_button_tooltip',
    'avoid_nested_conditionals',
    'prefer_early_return',
  }),

  /// Every rule of the package.
  strict('Every rule, including the opinionated ones.', null);

  const Preset(this.description, this._lints);

  final String description;
  final Set<String>? _lints;

  /// The opt-in lints enabled by this preset, in catalog order.
  List<String> get lints => [
    for (final rule in allRules)
      if (!rule.doc.enabledByDefault &&
          (_lints == null || _lints.contains(rule.name)))
        rule.name,
  ];
}
