import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/flutter_types.dart';

/// Reports helper methods that return widgets.
class AvoidWidgetHelperMethods extends AnalysisRule {
  AvoidWidgetHelperMethods() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_widget_helper_methods',
    "The helper method '{0}' returns a widget.",
    correctionMessage: 'Try extracting it into its own widget class.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_widget_helper_methods',
    category: RuleCategory.flutter,
    summary:
        'Reports methods of a widget or State (such as `_buildHeader`) that '
        'return a widget.',
    rationale:
        'A widget returned by a helper method is rebuilt every time the '
        'parent rebuilds: it cannot be const, gets no element of its own, '
        'and Flutter cannot skip it. A separate widget class can be const, '
        'rebuilds independently and shows up by name in DevTools. This '
        'replaces the old avoid_widget_rebuilds rule with a precise check.',
    bad: '''
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Widget _buildHeader() => const Text('Profile');

  @override
  Widget build(BuildContext context) => Column(children: [_buildHeader()]);
}''',
    good: '''
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Column(children: [_ProfileHeader()]);
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) => const Text('Profile');
}''',
    howToFix:
        'Methods passed as builder callbacks (`itemBuilder: _buildItem`) are '
        'not reported. '
        'Create a private StatelessWidget named after the helper (for '
        'example `_buildHeader` becomes `_Header`), move the method body '
        'into its `build` method and turn the method parameters and any '
        'State fields it reads into final constructor fields. Replace each '
        'call with the new widget, using `const` when all arguments are '
        'constant.',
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

  final AnalysisRule rule;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.isStatic || node.isOperator) return;
    if (node.body is EmptyFunctionBody) return;
    if (node.isGetter || node.isSetter) return;
    if (node.name.lexeme == 'build') return;
    if (hasOverrideAnnotation(node)) return;
    if (!(node.returnType?.type).isOrExtends('Widget')) return;

    final enclosingClass = node.thisOrAncestorOfType<ClassDeclaration>();
    if (enclosingClass == null) return;
    if (!enclosingClass.isFlutterWidget && !enclosingClass.isFlutterState) {
      return;
    }

    // `itemBuilder: _buildItem` is a builder callback, not a helper.
    final tearOffs = _TearOffFinder(node.name.lexeme);
    enclosingClass.body.visitChildren(tearOffs);
    if (tearOffs.found) return;

    rule.reportAtToken(node.name, arguments: [node.name.lexeme]);
  }
}

/// Finds references to a method that don't invoke it (tear-offs).
class _TearOffFinder extends RecursiveAstVisitor<void> {
  _TearOffFinder(this.name);

  final String name;
  bool found = false;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // Skip the name of the invoked method, visit everything else.
    node.target?.accept(this);
    node.typeArguments?.accept(this);
    node.argumentList.accept(this);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == name) found = true;
  }
}
