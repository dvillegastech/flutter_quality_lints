import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/flutter_types.dart';

/// Reports State lifecycle methods marked `async`.
class AvoidAsyncLifecycleMethods extends AnalysisRule {
  AvoidAsyncLifecycleMethods()
    : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_async_lifecycle_methods',
    "The lifecycle method '{0}' is marked 'async', but Flutter doesn't await "
        'it.',
    correctionMessage:
        'Try moving the asynchronous work to a separate method and calling '
        "it from '{0}'.",
    severity: DiagnosticSeverity.WARNING,
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_async_lifecycle_methods',
    category: RuleCategory.flutter,
    enabledByDefault: true,
    hasQuickFix: true,
    summary:
        'Reports initState, dispose, didChangeDependencies, didUpdateWidget, '
        'deactivate, activate and reassemble overrides marked async.',
    rationale:
        'The framework calls lifecycle methods synchronously and ignores the '
        'returned future. Everything after the first await runs after the '
        'first build (or after the State is gone, in dispose), errors are '
        'not reported to the framework, and `super.dispose()` placed after '
        'an await runs too late. Flutter throws in debug builds when '
        'initState or didUpdateWidget return a Future; in the other methods '
        'the mistake goes unnoticed.',
    bad: '''
@override
void initState() async {
  super.initState();
  _user = await repository.fetchUser();
}''',
    good: '''
@override
void initState() {
  super.initState();
  _loadUser();
}

Future<void> _loadUser() async {
  final user = await repository.fetchUser();
  if (!mounted) return;
  setState(() => _user = user);
}''',
    howToFix:
        'Remove `async` from the lifecycle method. Move the awaited code '
        'into a private `Future<void>` method and call it from the '
        'lifecycle method without awaiting (wrap in `unawaited(...)` if the '
        'unawaited_futures lint is on). In that new method check `mounted` '
        'after each await before touching setState or context. In '
        '`dispose`, keep `super.dispose()` synchronous and last.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addMethodDeclaration(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  static const _lifecycleMethods = {
    'initState',
    'dispose',
    'didChangeDependencies',
    'didUpdateWidget',
    'deactivate',
    'activate',
    'reassemble',
  };

  final AnalysisRule rule;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final name = node.name.lexeme;
    if (!_lifecycleMethods.contains(name)) return;
    if (!node.body.isAsynchronous) return;

    final enclosingClass = node.thisOrAncestorOfType<ClassDeclaration>();
    if (enclosingClass == null || !enclosingClass.isFlutterState) return;

    rule.reportAtToken(node.body.keyword ?? node.name, arguments: [name]);
  }
}
