import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/ast_utils.dart';
import '../utils/flutter_types.dart';

/// Reports `IconButton`s without a tooltip.
class RequireIconButtonTooltip extends AnalysisRule {
  RequireIconButtonTooltip() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'require_icon_button_tooltip',
    "This IconButton has no 'tooltip', so assistive technologies can't "
        'describe it.',
    correctionMessage:
        "Try adding a 'tooltip' that describes the action of the button.",
  );

  static const RuleDoc doc = RuleDoc(
    name: 'require_icon_button_tooltip',
    category: RuleCategory.accessibility,
    summary: 'Reports IconButton widgets created without a tooltip.',
    rationale:
        'An icon has no text. Without a tooltip, TalkBack and VoiceOver '
        'announce the control only as "button", and mouse or long-press '
        'users get no hint of what it does. The tooltip doubles as the '
        'semantic label.',
    bad: '''
IconButton(
  icon: const Icon(Icons.delete),
  onPressed: _delete,
)''',
    good: '''
IconButton(
  icon: const Icon(Icons.delete),
  tooltip: 'Delete item',
  onPressed: _delete,
)''',
    howToFix:
        'Add a `tooltip:` argument with a short description of the action '
        '(a verb phrase such as "Delete item", not the icon name). If the '
        'project uses localization (an `AppLocalizations`/`l10n` class), '
        'use a localized string instead of a literal.',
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
    if (!node.staticType.isExactly('IconButton')) return;

    if (node.argumentList.named('tooltip') != null) return;

    rule.reportAtNode(node.constructorName);
  }
}
