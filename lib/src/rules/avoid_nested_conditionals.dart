import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../config.dart';
import '../rule_doc.dart';

/// Reports `if` statements nested too deeply.
class AvoidNestedConditionals extends AnalysisRule {
  AvoidNestedConditionals() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_nested_conditionals',
    "This 'if' is nested {0} levels deep, which is more than the allowed {1}.",
    correctionMessage:
        'Try using guard clauses, combining conditions or extracting a '
        'function.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_nested_conditionals',
    category: RuleCategory.maintainability,
    summary:
        'Reports if statements nested more than 3 levels deep (else-if '
        'chains count as one level). The limit is configurable.',
    rationale:
        'Each nesting level is one more condition the reader must keep in '
        'mind. Deeply nested branches hide the main path of the function '
        'and are where untested combinations live.',
    bad: '''
if (user != null) {
  if (user.isActive) {
    if (cart.isNotEmpty) {
      if (payment.isValid) {
        submit();
      }
    }
  }
}''',
    good: '''
if (user == null || !user.isActive) return;
if (cart.isEmpty || !payment.isValid) return;
submit();''',
    howToFix:
        'Turn the outer conditions into guard clauses that return (or '
        '`continue` in a loop) early, merge conditions that have no code '
        'between them with `&&`, or extract the inner block into a function '
        'with a descriptive name. Use `switch` with patterns when the '
        'nesting is destructuring a value. Keep the exact same behavior for '
        'every combination, including existing `else` branches.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addIfStatement(this, _Visitor(this, QualityConfig.of(context)));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.config);

  final AnalysisRule rule;
  final QualityConfig config;

  @override
  void visitIfStatement(IfStatement node) {
    // Report only the statement that crosses the limit, not everything
    // nested inside it.
    final depth = _depthOf(node);
    if (depth != config.maxNestingDepth + 1) return;
    rule.reportAtToken(
      node.ifKeyword,
      arguments: [depth, config.maxNestingDepth],
    );
  }

  int _depthOf(IfStatement node) {
    var depth = 1;
    AstNode child = node;
    for (
      AstNode? parent = node.parent;
      parent != null && parent is! FunctionBody;
      parent = parent.parent
    ) {
      if (parent is IfStatement) {
        final isElseIf = child is IfStatement && parent.elseStatement == child;
        if (!isElseIf) depth++;
      }
      child = parent;
    }
    return depth;
  }
}
