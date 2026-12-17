import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/error/error.dart';

import '../config.dart';
import '../rule_doc.dart';

/// Reports functions and methods with too many lines.
class AvoidLongMethods extends AnalysisRule {
  AvoidLongMethods() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_long_methods',
    "'{0}' is {1} lines long, which is more than the {2} line limit.",
    correctionMessage:
        'Try extracting cohesive blocks into well named functions or widgets.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_long_methods',
    category: RuleCategory.maintainability,
    summary:
        'Reports function bodies longer than 60 lines (100 for widget build '
        'methods, which are mostly a declarative tree). Both limits are '
        'configurable. Test files are not checked.',
    rationale:
        'A function that does not fit on one screen usually does more than '
        'one thing. It is harder to name, test and review, and it is where '
        'merge conflicts concentrate.',
    bad: '''
Future<void> checkout() async {
  // 40 lines validating the cart...
  // 30 lines computing totals...
  // 30 lines calling the payment API and handling errors...
}''',
    good: '''
Future<void> checkout() async {
  _validateCart();
  final total = _computeTotal();
  await _pay(total);
}''',
    howToFix:
        'Find blocks that do one thing (often separated by blank lines or '
        'comments) and extract each into a private function named after '
        'what it does, passing what it needs as parameters. For `build` '
        'methods extract sub-trees into separate widget classes, not into '
        'helper methods. Do not change behavior, and do not compress the '
        'code onto fewer lines to get under the limit.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    // The `main` of a test file holds every test and is long by design.
    if (context.isInTestDirectory) return;
    final visitor = _Visitor(this, QualityConfig.of(context));
    registry.addMethodDeclaration(this, visitor);
    registry.addFunctionDeclaration(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.config);

  final AnalysisRule rule;
  final QualityConfig config;

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    _check(node.name, node.functionExpression.body, config.maxMethodLines);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final limit = node.name.lexeme == 'build'
        ? config.maxBuildLines
        : config.maxMethodLines;
    _check(node.name, node.body, limit);
  }

  void _check(Token name, FunctionBody body, int limit) {
    final unit = body.root;
    if (unit is! CompilationUnit) return;
    final lineInfo = unit.lineInfo;
    final lines =
        lineInfo.getLocation(body.end).lineNumber -
        lineInfo.getLocation(body.offset).lineNumber +
        1;
    if (lines <= limit) return;
    rule.reportAtToken(name, arguments: [name.lexeme, lines, limit]);
  }
}
