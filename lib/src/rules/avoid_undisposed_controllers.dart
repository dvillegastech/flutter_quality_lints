import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/flutter_types.dart';

/// Reports controllers, subscriptions and timers that a `State` creates but
/// never releases.
class AvoidUndisposedControllers extends AnalysisRule {
  AvoidUndisposedControllers()
    : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_undisposed_controllers',
    "'{0}' is created by this State but '{1}()' is never called on it.",
    correctionMessage: "Try calling '{2}' in the State's dispose method.",
    severity: DiagnosticSeverity.WARNING,
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_undisposed_controllers',
    category: RuleCategory.flutter,
    enabledByDefault: true,
    hasQuickFix: true,
    summary:
        'Reports controllers, focus nodes, stream subscriptions and timers '
        'created in a State that are never disposed, cancelled or closed.',
    rationale:
        'Objects such as AnimationController, TextEditingController, '
        'ScrollController, FocusNode, StreamSubscription and Timer hold '
        'listeners and native resources. If the State that created them does '
        'not release them they leak, and tickers or timers keep firing on a '
        'disposed widget.',
    bad: '''
class _FormState extends State<Form> {
  final _name = TextEditingController();

  @override
  Widget build(BuildContext context) => TextField(controller: _name);
}''',
    good: '''
class _FormState extends State<Form> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(controller: _name);
}''',
    howToFix:
        'Add (or extend) the `dispose()` override of the State and call the '
        'release method named in the message on the field: `.dispose()` for '
        'controllers, notifiers and focus nodes, `.cancel()` for '
        'StreamSubscription and Timer, `.close()` for StreamController. '
        'Release the fields before calling `super.dispose()`. Use `?.` when '
        'the field is nullable.',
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

  final AnalysisRule rule;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    if (!node.isFlutterState) return;

    final candidates = <String, (VariableDeclaration, String)>{};
    for (final member in node.body.members) {
      if (member is! FieldDeclaration || member.isStatic) continue;
      for (final variable in member.fields.variables) {
        final type = variable.declaredFragment?.element.type;
        final release = releaseMethodFor(type);
        if (release == null) continue;
        candidates[variable.name.lexeme] = (variable, release);
      }
    }
    if (candidates.isEmpty) return;

    final usage = _UsageCollector(candidates.keys.toSet());
    node.body.visitChildren(usage);

    for (final MapEntry(key: name, value: (variable, release))
        in candidates.entries) {
      if (!usage.owned.contains(name)) continue;
      if (usage.released.contains(name)) continue;
      rule.reportAtToken(
        variable.name,
        arguments: [name, release, releaseCallFor(variable, release)],
      );
    }
  }
}

/// The method that releases an object of [type] (`dispose`, `cancel` or
/// `close`), or `null` when the type doesn't need to be released.
String? releaseMethodFor(DartType? type) {
  if (type.isOrExtends('ChangeNotifier')) return 'dispose';
  if (type.isOrExtends('AnimationController')) return 'dispose';
  if (type.isOrExtends('StreamSubscription', uriPrefix: 'dart:async')) {
    return 'cancel';
  }
  if (type.isOrExtends('Timer', uriPrefix: 'dart:async')) return 'cancel';
  if (type.isOrExtends('StreamController', uriPrefix: 'dart:async')) {
    return 'close';
  }
  return null;
}

/// The expression that releases the field declared by [variable], such as
/// `_timer?.cancel()`.
String releaseCallFor(VariableDeclaration variable, String release) {
  final type = variable.declaredFragment?.element.type;
  final access = type?.nullabilitySuffix == NullabilitySuffix.question
      ? '?.'
      : '.';
  return '${variable.name.lexeme}$access$release()';
}

/// Finds which of the given fields are created by the class ("owned") and
/// which are released.
class _UsageCollector extends RecursiveAstVisitor<void> {
  _UsageCollector(this.fields);

  static const _releaseMethods = {'dispose', 'cancel', 'close'};

  final Set<String> fields;
  final Set<String> owned = {};
  final Set<String> released = {};

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final name = _fieldName(node.leftHandSide);
    if (name != null && _createsInstance(node.rightHandSide)) owned.add(name);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (_releaseMethods.contains(node.methodName.name)) {
      final name = _fieldName(node.realTarget);
      if (name != null) released.add(name);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final initializer = node.initializer;
    if (node.parent?.parent is FieldDeclaration &&
        initializer != null &&
        fields.contains(node.name.lexeme) &&
        _createsInstance(initializer)) {
      owned.add(node.name.lexeme);
    }
    super.visitVariableDeclaration(node);
  }

  /// Whether [expression] creates a new object, as opposed to borrowing one
  /// that is owned by someone else (for example `widget.controller`).
  bool _createsInstance(Expression expression) {
    final value = expression.unParenthesized;
    if (value is InstanceCreationExpression) return true;
    return value is MethodInvocation && value.methodName.name == 'listen';
  }

  String? _fieldName(Expression? target) {
    // `_controller!.dispose()` and `(_controller).dispose()`.
    var expression = target?.unParenthesized;
    while (expression is PostfixExpression &&
        expression.operator.type == TokenType.BANG) {
      expression = expression.operand.unParenthesized;
    }
    String? name;
    if (expression is SimpleIdentifier) {
      name = expression.name;
    } else if (expression is PropertyAccess &&
        expression.target is ThisExpression) {
      name = expression.propertyName.name;
    }
    return fields.contains(name) ? name : null;
  }
}
