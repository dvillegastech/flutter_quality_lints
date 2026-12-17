import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/ast_utils.dart';
import '../utils/flutter_types.dart';

/// Reports images without a semantic label.
class RequireImageSemanticLabel extends AnalysisRule {
  RequireImageSemanticLabel() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'require_image_semantic_label',
    "This Image has neither a 'semanticLabel' nor "
        "'excludeFromSemantics: true'.",
    correctionMessage:
        "Try describing the image with 'semanticLabel', or marking it as "
        "decorative with 'excludeFromSemantics: true'.",
  );

  static const RuleDoc doc = RuleDoc(
    name: 'require_image_semantic_label',
    category: RuleCategory.accessibility,
    summary:
        'Reports Image widgets that declare neither semanticLabel nor '
        'excludeFromSemantics.',
    rationale:
        'Screen readers either skip an unlabeled image or announce it as '
        '"image", so users miss content that is only conveyed visually. '
        'Deciding explicitly between "meaningful" and "decorative" is the '
        'equivalent of the alt attribute on the web.',
    bad: 'Image.network(product.photoUrl)',
    good: '''
Image.network(product.photoUrl, semanticLabel: product.name)

// Purely decorative:
Image.asset('assets/divider.png', excludeFromSemantics: true)''',
    howToFix:
        'Decide what the image communicates. If it carries information, add '
        '`semanticLabel:` with a short description of the content (use the '
        'relevant data, such as the product or user name, and a localized '
        'string when the project is localized). If it is decoration or '
        'repeats adjacent text, add `excludeFromSemantics: true`. Do not '
        'use the file name or "image" as the label. When you cannot tell '
        'from the code what the image shows, do not invent a description: '
        'mark it with `excludeFromSemantics: true` and ask the developer '
        'to confirm it is decorative.',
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
    if (!node.staticType.isExactly('Image')) return;
    final arguments = node.argumentList;
    if (arguments.named('semanticLabel') != null) return;
    if (arguments.named('excludeFromSemantics') != null) return;
    rule.reportAtNode(node.constructorName);
  }
}
