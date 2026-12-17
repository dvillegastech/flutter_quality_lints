import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/ast_utils.dart';
import '../utils/flutter_types.dart';

/// Reports `shrinkWrap: true` on scrollable lists.
class AvoidShrinkWrapInLists extends AnalysisRule {
  AvoidShrinkWrapInLists() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_shrink_wrap_in_lists',
    "'shrinkWrap: true' makes this list measure and build all of its "
        'children up front.',
    correctionMessage:
        'Try giving the list bounded space (Expanded, SizedBox) or composing '
        'slivers in a CustomScrollView.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_shrink_wrap_in_lists',
    category: RuleCategory.flutter,
    summary:
        'Reports ListView, GridView and other scroll views with '
        'shrinkWrap: true.',
    rationale:
        'A shrink-wrapped list has to lay out every child to know its own '
        'size, which defeats lazy building: a 1,000 item ListView.builder '
        'builds 1,000 items. It is usually added to silence an "unbounded '
        'height" error when a list is placed inside a Column or another '
        'scroll view.',
    bad: '''
Column(
  children: [
    const Header(),
    ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) => ItemTile(items[index]),
    ),
  ],
)''',
    good: '''
Column(
  children: [
    const Header(),
    Expanded(
      child: ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) => ItemTile(items[index]),
      ),
    ),
  ],
)''',
    howToFix:
        'First check what the list is inside of. In a Column/Flex that does '
        'not scroll: remove `shrinkWrap` (and the '
        'NeverScrollableScrollPhysics that usually comes with it) and wrap '
        'the list in Expanded. Inside another scroll view (Expanded does '
        'not work there): replace the outer scrollable with a '
        'CustomScrollView, turn this list into a SliverList/SliverGrid and '
        'wrap the other children in SliverToBoxAdapter. A FutureBuilder, '
        'StreamBuilder or Builder around the list can stay: place it in '
        '`slivers:` and return the sliver from its builder. ListView adds '
        'safe-area padding that slivers do not; add a SliverPadding or '
        'SliverSafeArea if the list touches the screen edges. A '
        'shrink-wrapped list that is known to be short (a few fixed items '
        'in a dialog) can be kept with an ignore comment.',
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
    final shrinkWrap = node.argumentList.named('shrinkWrap');
    if (shrinkWrap == null) return;
    final value = shrinkWrap.argumentExpression;
    if (value is! BooleanLiteral || !value.value) return;
    if (!node.staticType.isOrExtends('ScrollView')) return;

    rule.reportAtNode(shrinkWrap);
  }
}
