import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../config.dart';
import '../rule_doc.dart';
import '../utils/flutter_types.dart';

/// Reports unexplained numbers used in comparisons and arithmetic.
class AvoidMagicNumbers extends AnalysisRule {
  AvoidMagicNumbers() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_magic_numbers',
    'The number {0} is used here without a name that explains it.',
    correctionMessage: 'Try extracting it into a named constant.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_magic_numbers',
    category: RuleCategory.maintainability,
    summary:
        'Reports numeric literals used directly in comparisons and '
        'arithmetic.',
    rationale:
        'In `if (attempts > 3)` or `price * 0.21` the number carries a '
        'business rule that the reader has to guess, and the same value '
        'tends to get duplicated. The rule looks at logic, not layout: '
        'values passed to widgets (`EdgeInsets.all(16)`), arithmetic inside '
        'widget, State, painter and render object classes, and named '
        'literal expressions (`aspectRatio: 16 / 9`) are not reported.',
    bad: '''
if (password.length < 12) return 'Too short';
final total = subtotal * 1.21;''',
    good: '''
const minPasswordLength = 12;
const vatMultiplier = 1.21;

if (password.length < minPasswordLength) return 'Too short';
final total = subtotal * vatMultiplier;''',
    howToFix:
        'Declare a `const` named after what the number means (not after its '
        'value: `maxRetries`, not `three`) and use it in the expression. '
        'Put it as a private top-level const or a `static const` of the '
        'class, and reuse an existing constant if the project already has '
        'one for the same concept. 0, 1, 2, 10, 100, 1000 and 0.5 (the list '
        'is configurable) and literals in const declarations, default '
        'values, annotations and index expressions are allowed.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    final visitor = _Visitor(this, QualityConfig.of(context));
    registry.addIntegerLiteral(this, visitor);
    registry.addDoubleLiteral(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.config);

  final QualityConfig config;

  static const _operators = {
    TokenType.PLUS,
    TokenType.MINUS,
    TokenType.STAR,
    TokenType.SLASH,
    TokenType.TILDE_SLASH,
    TokenType.PERCENT,
    TokenType.LT,
    TokenType.LT_EQ,
    TokenType.GT,
    TokenType.GT_EQ,
    TokenType.EQ_EQ,
    TokenType.BANG_EQ,
  };

  final AnalysisRule rule;

  @override
  void visitDoubleLiteral(DoubleLiteral node) => _check(node, node.value);

  @override
  void visitIntegerLiteral(IntegerLiteral node) => _check(node, node.value);

  void _check(Literal node, num? value) {
    if (value == null || config.allowedNumbers.contains(value)) return;

    // Skip the sign and parentheses: `x > -(5)`.
    AstNode operand = node;
    while (operand.parent is ParenthesizedExpression ||
        (operand.parent is PrefixExpression &&
            (operand.parent as PrefixExpression).operator.type ==
                TokenType.MINUS)) {
      operand = operand.parent!;
    }

    final parent = operand.parent;
    if (parent is! BinaryExpression) return;
    if (!_operators.contains(parent.operator.type)) return;
    if (_isInNamedOrConstantContext(parent)) return;
    if (_isNamedLiteralExpression(parent)) return;
    if (_isInUiClass(parent)) return;

    rule.reportAtNode(node, arguments: [node.toSource()]);
  }

  /// Whether [expression] is made only of literals and is the value of a
  /// named argument or of a variable, which name it: `aspectRatio: 16 / 9`.
  bool _isNamedLiteralExpression(BinaryExpression expression) {
    bool isLiteral(Expression operand) {
      final value = operand.unParenthesized;
      if (value is PrefixExpression) return isLiteral(value.operand);
      return value is IntegerLiteral || value is DoubleLiteral;
    }

    if (!isLiteral(expression.leftOperand) ||
        !isLiteral(expression.rightOperand)) {
      return false;
    }
    final owner = expression.parent;
    return owner is NamedArgument || owner is VariableDeclaration;
  }

  /// Whether [node] is inside a widget, State, painter, clipper or render
  /// object, where numbers are sizes, offsets and fractions of the layout.
  bool _isInUiClass(AstNode node) {
    final element = node
        .thisOrAncestorOfType<ClassDeclaration>()
        ?.declaredFragment
        ?.element;
    return _uiClasses.any(element.isOrExtends);
  }

  static const _uiClasses = [
    'Widget',
    'State',
    'CustomPainter',
    'CustomClipper',
    'RenderObject',
  ];

  /// Whether [node] is part of a declaration that already names the number,
  /// or of a place where a constant can't be avoided.
  bool _isInNamedOrConstantContext(AstNode node) {
    for (
      AstNode? parent = node.parent;
      parent != null;
      parent = parent.parent
    ) {
      if (parent is FunctionBody) return false;
      if (parent is VariableDeclarationList && parent.isConst) return true;
      if (parent is FieldDeclaration && parent.isStatic) return true;
      if (parent is TopLevelVariableDeclaration) return true;
      if (parent is FormalParameterDefaultClause) return true;
      if (parent is Annotation) return true;
      if (parent is IndexExpression) return true;
      if (parent is InstanceCreationExpression && parent.isConst) return true;
      if (parent is EnumConstantDeclaration) return true;
    }
    return false;
  }
}
