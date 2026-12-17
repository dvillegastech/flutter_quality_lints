import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// Inserts `if (!mounted) return;` before the statement that calls
/// `setState`.
class AddMountedCheck extends ResolvedCorrectionProducer {
  AddMountedCheck({required super.context});

  static const _kind = FixKind(
    'flutter_quality_lints.fix.addMountedCheck',
    DartFixKindPriority.standard,
    "Add 'if (!mounted) return;'",
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final statement = node.thisOrAncestorOfType<Statement>();
    if (statement == null || statement.parent is! Block) return;

    // A bare `return;` is only valid when the function returns nothing.
    final body = statement.thisOrAncestorOfType<FunctionBody>();
    final owner = body?.parent;
    if (owner is MethodDeclaration && !_returnsNothing(owner.returnType)) {
      return;
    }
    if (owner is FunctionExpression) {
      final declaration = owner.parent;
      if (declaration is FunctionDeclaration &&
          !_returnsNothing(declaration.returnType)) {
        return;
      }
    }

    final indent = utils.getLinePrefix(statement.offset);
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(
        statement.offset,
        'if (!mounted) return;$defaultEol$indent',
      );
    });
  }

  bool _returnsNothing(TypeAnnotation? returnType) {
    if (returnType == null) return true;
    final source = returnType.toSource();
    return source == 'void' || source == 'Future<void>';
  }
}
