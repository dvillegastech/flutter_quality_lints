import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/ast_utils.dart';
import '../utils/flutter_types.dart';

/// Reports GlobalKeys created inside a build method.
class AvoidGlobalKeyInBuild extends AnalysisRule {
  AvoidGlobalKeyInBuild() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_global_key_in_build',
    'A new GlobalKey is created on every build, which throws away the state '
        'of the widget it is attached to.',
    correctionMessage: 'Try storing the key in a field of the State.',
    severity: DiagnosticSeverity.WARNING,
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_global_key_in_build',
    category: RuleCategory.flutter,
    enabledByDefault: true,
    summary:
        'Reports GlobalKey (and subclasses such as `GlobalKey<FormState>`) '
        'instances created inside a build method.',
    rationale:
        'A widget is matched to its previous state by key. A GlobalKey '
        'created in build is a different key on every rebuild, so Flutter '
        'disposes the old subtree and builds a new one: forms lose their '
        'input, animations restart and focus is dropped.',
    bad: '''
@override
Widget build(BuildContext context) {
  final formKey = GlobalKey<FormState>();
  return Form(key: formKey, child: const LoginFields());
}''',
    good: '''
final _formKey = GlobalKey<FormState>();

@override
Widget build(BuildContext context) {
  return Form(key: _formKey, child: const LoginFields());
}''',
    howToFix:
        'Move the key to a `final` field of the State class and reference '
        'the field in build. If the widget is a StatelessWidget, convert it '
        'to a StatefulWidget first (a field of a StatelessWidget is '
        'recreated with the widget). Do not make the key `static`: it would '
        'be shared by every instance of the widget.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!node.staticType.isOrExtends('GlobalKey')) return;
    if (!runsOnEveryBuild(node)) return;
    rule.reportAtNode(node);
  }
}
