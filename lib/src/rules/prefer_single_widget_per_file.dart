import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';
import '../utils/flutter_types.dart';

/// Reports files that declare more than one public widget.
class PreferSingleWidgetPerFile extends AnalysisRule {
  PreferSingleWidgetPerFile() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'prefer_single_widget_per_file',
    "'{0}' is the second public widget declared in this file.",
    correctionMessage:
        'Try moving it to its own file, or making it private if it is only '
        'used here.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'prefer_single_widget_per_file',
    category: RuleCategory.maintainability,
    summary:
        'Reports the second and following public widget classes declared '
        'in one file. Private widgets are allowed.',
    rationale:
        'A file with several public widgets is hard to find by name, grows '
        'without bound and couples unrelated widgets through shared '
        'imports. Private helper widgets (`_Header`) are fine: they are an '
        'implementation detail of the public one.',
    bad: '''
// profile_page.dart
class ProfilePage extends StatelessWidget { /* ... */ }

class ProfileAvatar extends StatelessWidget { /* ... */ }''',
    good: '''
// profile_page.dart
class ProfilePage extends StatelessWidget { /* ... */ }

// profile_avatar.dart
class ProfileAvatar extends StatelessWidget { /* ... */ }''',
    howToFix:
        'If the widget is used from other files, move the class (and its '
        'State class, if any) to a new file named after it in snake_case in '
        'the same folder, add the imports it needs, and import the new file '
        'where the widget is used. If it is only used in this file, make it '
        'private by prefixing the name with an underscore. If it is not '
        'used anywhere, move it to its own file as well and tell the '
        'developer it looks unused; do not delete it.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addCompilationUnit(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final publicWidgets = node.declarations
        .whereType<ClassDeclaration>()
        .where((declaration) => declaration.isFlutterWidget)
        .map((declaration) => declaration.namePart.typeName)
        .where((name) => !name.lexeme.startsWith('_'));

    for (final name in publicWidgets.skip(1)) {
      rule.reportAtToken(name, arguments: [name.lexeme]);
    }
  }
}
