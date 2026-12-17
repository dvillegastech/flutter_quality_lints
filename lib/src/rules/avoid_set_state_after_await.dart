import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/flutter_types.dart';

/// Reports `setState` calls that run after an `await` without checking
/// `mounted` first.
class AvoidSetStateAfterAwait extends AnalysisRule {
  AvoidSetStateAfterAwait() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_set_state_after_await',
    "'setState' is called after an 'await' without checking 'mounted'.",
    correctionMessage:
        "Try adding 'if (!mounted) return;' between the 'await' and the "
        "'setState' call.",
    severity: DiagnosticSeverity.WARNING,
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_set_state_after_await',
    category: RuleCategory.flutter,
    enabledByDefault: true,
    hasQuickFix: true,
    summary:
        'Reports setState calls that run after an await without a mounted '
        'check.',
    rationale:
        'While the future is pending the user can leave the screen and the '
        'State gets disposed. Calling setState on a disposed State throws '
        '"setState() called after dispose()". The official '
        'use_build_context_synchronously lint covers BuildContext but not '
        'setState.',
    bad: '''
Future<void> _load() async {
  final user = await repository.fetchUser();
  setState(() => _user = user);
}''',
    good: '''
Future<void> _load() async {
  final user = await repository.fetchUser();
  if (!mounted) return;
  setState(() => _user = user);
}''',
    howToFix:
        'Insert `if (!mounted) return;` on the line right before the '
        'setState call (after the last await). If the function must return '
        'a value, wrap the call instead: `if (mounted) setState(...)`. Do not '
        'move the setState call above the await.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != 'setState' || node.realTarget != null) return;

    final body = node.thisOrAncestorOfType<FunctionBody>();
    if (body == null || !body.isAsynchronous) return;

    final enclosingClass = node.thisOrAncestorOfType<ClassDeclaration>();
    if (enclosingClass == null || !enclosingClass.isFlutterState) return;

    final collector = _BodyCollector(body);
    body.visitChildren(collector);

    final awaitsBefore = collector.awaits.where((a) => a.end <= node.offset);
    if (awaitsBefore.isEmpty) return;
    final lastAwaitEnd = awaitsBefore
        .map((a) => a.end)
        .reduce((a, b) => a > b ? a : b);

    if (_isInsideMountedBranch(node, body)) return;

    final hasEarlyExit = collector.ifStatements.any(
      (statement) =>
          statement.offset >= lastAwaitEnd &&
          statement.end <= node.offset &&
          _isNotMountedGuard(statement),
    );
    if (hasEarlyExit) return;

    rule.reportAtNode(node.methodName);
  }

  /// Whether [node] sits in the `then` branch of an `if (mounted)` statement.
  bool _isInsideMountedBranch(AstNode node, FunctionBody body) {
    AstNode child = node;
    AstNode? parent = node.parent;
    while (parent != null && parent != body) {
      if (parent is IfStatement && parent.thenStatement == child) {
        final condition = parent.expression.toSource();
        if (_mentionsMounted(condition) && !_negatesMounted(condition)) {
          return true;
        }
      }
      child = parent;
      parent = parent.parent;
    }
    return false;
  }

  /// Whether [statement] is `if (!mounted) return;` (or throws).
  bool _isNotMountedGuard(IfStatement statement) {
    if (!_negatesMounted(statement.expression.toSource())) return false;
    final then = statement.thenStatement;
    if (_exits(then)) return true;
    return then is Block &&
        then.statements.isNotEmpty &&
        _exits(then.statements.last);
  }

  bool _exits(Statement statement) =>
      statement is ReturnStatement ||
      (statement is ExpressionStatement &&
          statement.expression is ThrowExpression);

  static final _mounted = RegExp(r'\bmounted\b');
  static final _notMounted = RegExp(
    r'!\s*(\w+\.)*mounted\b|\bmounted\s*==\s*false',
  );

  bool _mentionsMounted(String source) => _mounted.hasMatch(source);

  bool _negatesMounted(String source) => _notMounted.hasMatch(source);
}

/// Collects the `await` expressions and `if` statements that belong directly
/// to a function body, without descending into nested closures.
class _BodyCollector extends RecursiveAstVisitor<void> {
  _BodyCollector(this.body);

  final FunctionBody body;
  final List<AwaitExpression> awaits = [];
  final List<IfStatement> ifStatements = [];

  @override
  void visitAwaitExpression(AwaitExpression node) {
    awaits.add(node);
    super.visitAwaitExpression(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    // Nested closures have their own asynchronous context.
  }

  @override
  void visitIfStatement(IfStatement node) {
    ifStatements.add(node);
    super.visitIfStatement(node);
  }
}
