import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/flutter_types.dart';

/// Reports `MediaQuery.of(context).size` style accesses.
class PreferMediaQueryAspectMethods extends AnalysisRule {
  PreferMediaQueryAspectMethods()
    : super(name: doc.name, description: doc.summary);

  /// The `MediaQueryData` properties that have a dedicated
  /// `MediaQuery.<property>Of` method.
  static const Set<String> aspects = {
    'size',
    'orientation',
    'devicePixelRatio',
    'textScaler',
    'platformBrightness',
    'padding',
    'viewInsets',
    'viewPadding',
    'systemGestureInsets',
    'alwaysUse24HourFormat',
    'accessibleNavigation',
    'invertColors',
    'highContrast',
    'disableAnimations',
    'boldText',
    'navigationMode',
    'gestureSettings',
    'displayFeatures',
  };

  static const LintCode code = LintCode(
    'prefer_media_query_aspect_methods',
    "'MediaQuery.of(context).{0}' rebuilds this widget when any MediaQuery "
        'property changes.',
    correctionMessage: "Try using 'MediaQuery.{0}Of(context)'.",
  );

  static const RuleDoc doc = RuleDoc(
    name: 'prefer_media_query_aspect_methods',
    category: RuleCategory.flutter,
    hasQuickFix: true,
    summary:
        'Reports `MediaQuery.of(context).size` style reads when a dedicated '
        'method such as `MediaQuery.sizeOf(context)` exists.',
    rationale:
        '`MediaQuery.of` subscribes the widget to the whole MediaQueryData. '
        'Opening the keyboard changes `viewInsets`, so every widget that '
        'only wanted `size` rebuilds on each animation frame. The aspect '
        'methods (`sizeOf`, `paddingOf`, `viewInsetsOf`...) subscribe to a '
        'single property.',
    bad: 'final width = MediaQuery.of(context).size.width;',
    good: 'final width = MediaQuery.sizeOf(context).width;',
    howToFix:
        'Replace `MediaQuery.of(context).<property>` with '
        '`MediaQuery.<property>Of(context)`, keeping whatever follows '
        '(`.width`, `.bottom`...). If one build method reads several '
        'properties, convert each access separately; do not go back to '
        'storing `MediaQuery.of(context)` in a variable.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addPropertyAccess(this, _Visitor(this));
  }

  /// The `MediaQuery.of(...)` invocation that [node] reads a known aspect
  /// from, or `null` when [node] is something else.
  static MethodInvocation? mediaQueryOf(PropertyAccess node) {
    if (!aspects.contains(node.propertyName.name)) return null;
    final target = node.realTarget;
    if (target is! MethodInvocation || target.methodName.name != 'of') {
      return null;
    }
    final receiver = target.realTarget;
    if (receiver is! SimpleIdentifier || receiver.name != 'MediaQuery') {
      return null;
    }
    if (!target.staticType.isExactly('MediaQueryData')) return null;
    return target;
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (PreferMediaQueryAspectMethods.mediaQueryOf(node) == null) return;
    rule.reportAtNode(node, arguments: [node.propertyName.name]);
  }
}
