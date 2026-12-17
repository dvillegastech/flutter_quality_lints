import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/ast_utils.dart';
import '../utils/flutter_types.dart';

/// Reports futures and streams created in the arguments of a
/// FutureBuilder/StreamBuilder.
class AvoidInlineFutureInBuilder extends AnalysisRule {
  AvoidInlineFutureInBuilder()
    : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_inline_future_in_builder',
    'This {0} is created during build, so {1} restarts it on every rebuild.',
    correctionMessage:
        'Try creating it once (for example in initState) and passing the '
        'stored value.',
    severity: DiagnosticSeverity.WARNING,
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_inline_future_in_builder',
    category: RuleCategory.flutter,
    enabledByDefault: true,
    summary:
        'Reports FutureBuilder/StreamBuilder whose future or stream is '
        'created by a call inside the build method.',
    rationale:
        'build can run on every frame. `FutureBuilder(future: api.load())` '
        'starts a new request each time the widget rebuilds (keyboard, '
        'theme, parent setState), resets the snapshot to waiting and makes '
        'the UI flicker; with streams it re-subscribes and can duplicate '
        'reads that are billed. The Flutter docs state that the future must '
        'be obtained earlier, not created during build.',
    bad: '''
@override
Widget build(BuildContext context) {
  return FutureBuilder<User>(
    future: repository.fetchUser(),
    builder: (context, snapshot) => UserView(snapshot.data),
  );
}''',
    good: '''
late final Future<User> _user = repository.fetchUser();

@override
Widget build(BuildContext context) {
  return FutureBuilder<User>(
    future: _user,
    builder: (context, snapshot) => UserView(snapshot.data),
  );
}''',
    howToFix:
        'Store the future/stream in the State: declare a field '
        '(`late final Future<T> _x = ...;` or assign it in `initState`) and '
        'pass the field to the builder. If the widget is a StatelessWidget, '
        'convert it to a StatefulWidget or receive the future from the '
        'parent. If it depends on a widget property, recreate it in '
        '`didUpdateWidget` when that property changes. To refresh on '
        'demand, assign a new future inside `setState`.',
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
    final String builder;
    final String argumentName;
    if (node.staticType.isExactly('FutureBuilder')) {
      (builder, argumentName) = ('FutureBuilder', 'future');
    } else if (node.staticType.isExactly('StreamBuilder')) {
      (builder, argumentName) = ('StreamBuilder', 'stream');
    } else {
      return;
    }

    final argument = node.argumentList.named(argumentName);
    if (argument == null) return;
    final value = argument.argumentExpression.unParenthesized;
    final createsNew =
        value is MethodInvocation ||
        value is InstanceCreationExpression ||
        value is FunctionExpressionInvocation;
    if (!createsNew) return;
    if (!runsOnEveryBuild(node)) return;

    rule.reportAtNode(value, arguments: [argumentName, builder]);
  }
}
