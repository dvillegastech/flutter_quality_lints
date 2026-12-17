import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/ast_utils.dart';
import '../utils/flutter_types.dart';

/// Reports scrollable `Column`s whose children are generated from a
/// collection.
class PreferSliversOverColumns extends AnalysisRule {
  PreferSliversOverColumns() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'prefer_slivers_over_columns',
    'This Column builds a dynamic list of children eagerly inside a '
        'SingleChildScrollView.',
    correctionMessage:
        'Try using ListView.builder, or a CustomScrollView with a SliverList.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'prefer_slivers_over_columns',
    category: RuleCategory.flutter,
    summary:
        'Reports a Column inside a SingleChildScrollView whose children are '
        'generated from a collection (for, spread or map).',
    rationale:
        'A Column lays out and paints every child even when it is off '
        'screen. With a list that grows with data this means long first '
        'frames and janky scrolling. Lazy lists (ListView.builder, '
        'SliverList) only build what is visible.',
    bad: '''
SingleChildScrollView(
  child: Column(
    children: [
      const Header(),
      for (final item in items) ItemTile(item),
    ],
  ),
)''',
    good: '''
CustomScrollView(
  slivers: [
    const SliverToBoxAdapter(child: Header()),
    SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, index) => ItemTile(items[index]),
    ),
  ],
)''',
    howToFix:
        'If every child comes from the collection, replace the '
        'SingleChildScrollView + Column with `ListView.builder(itemCount:, '
        'itemBuilder:)`. If there are fixed children around the generated '
        'ones, use a CustomScrollView: wrap each fixed child in '
        'SliverToBoxAdapter and render the collection with '
        'SliverList.builder. Keep any padding by using the `padding` '
        'argument of ListView or a SliverPadding. A Column centers its '
        'children horizontally and a sliver stretches them to the full '
        'width, so wrap a fixed child in Center or Align when it must keep '
        'its size and position.',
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
    if (!node.staticType.isExactly('Column')) return;

    final children = node.argumentList.named('children');
    if (children == null || !_isGenerated(children.argumentExpression)) return;
    if (!_isInsideSingleChildScrollView(node)) return;

    rule.reportAtNode(node.constructorName);
  }

  bool _isGenerated(Expression expression) {
    final value = expression.unParenthesized;
    if (value is ListLiteral) {
      return value.elements.any(
        (element) =>
            element is ForElement ||
            (element is SpreadElement && element.expression is! ListLiteral),
      );
    }
    // `items.map(...).toList()` or `List.generate(...)`.
    return value is MethodInvocation || value is InstanceCreationExpression;
  }

  bool _isInsideSingleChildScrollView(AstNode node) {
    for (
      AstNode? parent = node.parent;
      parent != null && parent is! FunctionBody;
      parent = parent.parent
    ) {
      if (parent is InstanceCreationExpression &&
          parent.staticType.isExactly('SingleChildScrollView')) {
        // A Column inside a horizontal scroll view is not the scrolled list.
        final direction = parent.argumentList
            .named('scrollDirection')
            ?.argumentExpression
            .toSource();
        return direction == null || direction.endsWith('vertical');
      }
    }
    return false;
  }
}
