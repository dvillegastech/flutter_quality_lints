import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/flutter_types.dart';

/// Reports `State` classes that hold no state at all.
class PreferStatelessWidgets extends AnalysisRule {
  PreferStatelessWidgets() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'prefer_stateless_widgets',
    "'{0}' has no fields, lifecycle overrides, mixins, 'setState' calls or "
        "'mounted' checks.",
    correctionMessage: 'Try converting the widget to a StatelessWidget.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'prefer_stateless_widgets',
    category: RuleCategory.flutter,
    summary:
        'Reports StatefulWidgets whose State has no fields, lifecycle '
        'overrides, mixins or setState calls.',
    rationale:
        'A StatefulWidget without state costs an extra class and an extra '
        'element to maintain, and tells the reader the widget changes over '
        'time when it does not. Code generators and AI assistants tend to '
        'scaffold StatefulWidget by default.',
    bad: '''
class Greeting extends StatefulWidget {
  const Greeting({super.key});

  @override
  State<Greeting> createState() => _GreetingState();
}

class _GreetingState extends State<Greeting> {
  @override
  Widget build(BuildContext context) => const Text('Hello');
}''',
    good: '''
class Greeting extends StatelessWidget {
  const Greeting({super.key});

  @override
  Widget build(BuildContext context) => const Text('Hello');
}''',
    howToFix:
        'Change the widget to extend StatelessWidget, move the `build` '
        'method from the State class into the widget, replace every '
        '`widget.foo` reference with `foo`, then delete `createState` and '
        'the State class. Other methods of the State move to the widget '
        'too; a StatelessWidget has no `context` field, so pass the '
        'BuildContext to them as a parameter.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addClassDeclaration(this, _Visitor(this));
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
  void visitClassDeclaration(ClassDeclaration node) {
    if (!node.isFlutterState) return;
    if (node.abstractKeyword != null) return;
    if (node.withClause != null) return;

    for (final member in node.body.members) {
      if (member is FieldDeclaration && !member.isStatic) return;
      if (member is MethodDeclaration &&
          _lifecycleMethods.contains(member.name.lexeme)) {
        return;
      }
    }

    final finder = _SetStateFinder();
    node.body.visitChildren(finder);
    if (finder.found) return;

    final name = node.namePart.typeName;
    rule.reportAtToken(name, arguments: [name.lexeme]);
  }
}

class _SetStateFinder extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'setState') found = true;
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    // `onPressed: setState` style tear-offs, and `mounted` checks, which only
    // a State can make.
    if (node.name == 'setState' || node.name == 'mounted') found = true;
  }
}
