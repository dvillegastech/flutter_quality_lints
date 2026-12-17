import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../config.dart';
import '../rule_doc.dart';
import 'enforce_layer_dependencies.dart';

/// Reports Flutter UI imports in the domain layer.
class AvoidFlutterImportsInDomain extends AnalysisRule {
  AvoidFlutterImportsInDomain()
    : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_flutter_imports_in_domain',
    "The domain layer must not depend on the UI framework ('{0}').",
    correctionMessage:
        "Try using plain Dart types, or 'package:flutter/foundation.dart' "
        'if you only need annotations or ChangeNotifier.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_flutter_imports_in_domain',
    category: RuleCategory.architecture,
    summary:
        'Reports imports of Flutter UI libraries (material, widgets, '
        'cupertino, rendering, painting, dart:ui) in files under a domain '
        'folder.',
    rationale:
        'Entities and use cases that reference Color, BuildContext or '
        'Widget can only be tested with the Flutter test harness, cannot be '
        'shared with a backend or CLI, and invite UI decisions into '
        'business rules. `package:flutter/foundation.dart` is allowed.',
    bad: '''
// lib/domain/entities/category.dart
import 'package:flutter/material.dart';

class Category {
  const Category(this.name, this.color);
  final String name;
  final Color color;
}''',
    good: '''
// lib/domain/entities/category.dart
class Category {
  const Category(this.name, this.colorValue);
  final String name;
  final int colorValue; // mapped to a Color in the presentation layer
}''',
    howToFix:
        'Replace UI types in the domain file with plain Dart values (an int '
        'for a color, an enum for an icon or a text style) and convert them '
        'to Flutter types in the presentation layer, for example with an '
        'extension on the entity. If the import is only for `@immutable`, '
        '`ValueNotifier` or `ChangeNotifier`, import '
        '`package:flutter/foundation.dart` (or `package:meta/meta.dart`) '
        'instead. If the code needs a BuildContext it belongs in the '
        'presentation layer: move it there.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addImportDirective(
      this,
      _Visitor(this, context, QualityConfig.of(context)),
    );
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context, this.config);

  final QualityConfig config;

  static final _uiLibrary = RegExp(
    r'^(dart:ui|package:flutter/(?!foundation\.dart$).*)$',
  );

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitImportDirective(ImportDirective node) {
    final uri = node.uri.stringValue;
    if (uri == null || !_uiLibrary.hasMatch(uri)) return;

    final unit = context.currentUnit ?? context.definingUnit;
    if (ArchitectureLayer.ofPath(unit.file.path, config) !=
        ArchitectureLayer.domain) {
      return;
    }
    rule.reportAtNode(node.uri, arguments: [uri]);
  }
}
