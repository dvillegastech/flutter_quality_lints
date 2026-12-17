import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../config.dart';
import '../rule_doc.dart';

/// Reports functions whose whole body is wrapped in a single `if`.
class PreferEarlyReturn extends AnalysisRule {
  PreferEarlyReturn() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'prefer_early_return',
    "The whole function body is wrapped in this 'if'.",
    correctionMessage:
        'Try inverting the condition and returning early to remove one level '
        'of nesting.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'prefer_early_return',
    category: RuleCategory.maintainability,
    summary:
        'Reports functions whose body is a single if without else that '
        'wraps 3 or more statements (configurable).',
    rationale:
        'When the precondition wraps the whole body, the real work of the '
        'function is indented one level for no reason and the reader has to '
        'scan to the end to confirm nothing happens otherwise. A guard '
        'clause states the precondition once and gets out of the way.',
    bad: '''
void save(User? user) {
  if (user != null) {
    validate(user);
    repository.save(user);
    notifyListeners();
  }
}''',
    good: '''
void save(User? user) {
  if (user == null) return;
  validate(user);
  repository.save(user);
  notifyListeners();
}''',
    howToFix:
        'Negate the condition, return immediately when it holds, and '
        'un-indent the former body after it. Negate correctly: `a && b` '
        'becomes `!a || !b`, `x != null` becomes `x == null`. Type '
        'promotion still works after `if (x == null) return;`.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addBlockFunctionBody(
      this,
      _Visitor(this, QualityConfig.of(context)),
    );
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.config);

  final AnalysisRule rule;
  final QualityConfig config;

  @override
  void visitBlockFunctionBody(BlockFunctionBody node) {
    // Generators and closures passed as arguments read fine as they are.
    if (node.isGenerator) return;
    final owner = node.parent;
    if (owner is FunctionExpression && owner.parent is! FunctionDeclaration) {
      return;
    }

    final statements = node.block.statements;
    if (statements.length != 1) return;
    final statement = statements.single;
    if (statement is! IfStatement) return;
    if (statement.elseStatement != null) return;
    // `if (x case Foo(:final y))` binds variables: it can't simply be negated.
    if (statement.caseClause != null) return;

    final then = statement.thenStatement;
    if (then is! Block) return;
    if (then.statements.length < config.minEarlyReturnStatements) return;

    rule.reportAtToken(statement.ifKeyword);
  }
}
