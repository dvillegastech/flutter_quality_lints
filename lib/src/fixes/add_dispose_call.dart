import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../rules/avoid_undisposed_controllers.dart';

/// Releases a controller in the `dispose` method of the State, creating the
/// method when the State doesn't override it yet.
class AddDisposeCall extends ResolvedCorrectionProducer {
  AddDisposeCall({required super.context});

  static const _kind = FixKind(
    'flutter_quality_lints.fix.addDisposeCall',
    DartFixKindPriority.standard,
    "Call '{0}' in dispose()",
  );

  String _call = '';

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => [_call];

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final variable = node.thisOrAncestorOfType<VariableDeclaration>();
    final classBody = node.thisOrAncestorOfType<ClassDeclaration>()?.body;
    if (variable == null || classBody is! BlockClassBody) return;

    final release = releaseMethodFor(variable.declaredFragment?.element.type);
    if (release == null) return;
    _call = releaseCallFor(variable, release);

    final methods = classBody.members.whereType<MethodDeclaration>();
    final dispose = methods
        .where((method) => method.name.lexeme == 'dispose')
        .firstOrNull;

    if (dispose == null) {
      await _createDispose(builder, classBody, methods);
      return;
    }

    final body = dispose.body;
    if (body is! BlockFunctionBody) return;
    final superCall = body.block.statements.where(_isSuperDispose).firstOrNull;
    await builder.addDartFileEdit(file, (builder) {
      if (superCall != null) {
        // Release the field before the State itself is disposed.
        final indent = utils.getLinePrefix(superCall.offset);
        builder.addSimpleInsertion(
          superCall.offset,
          '$_call;$defaultEol$indent',
        );
      } else {
        final indent = '${utils.getLinePrefix(dispose.offset)}  ';
        builder.addSimpleInsertion(
          body.block.leftBracket.end,
          '$defaultEol$indent$_call;',
        );
      }
    });
  }

  Future<void> _createDispose(
    ChangeBuilder builder,
    BlockClassBody classBody,
    Iterable<MethodDeclaration> methods,
  ) async {
    final eol = defaultEol;
    String method(String indent) =>
        '@override$eol'
        '${indent}void dispose() {$eol'
        '$indent  $_call;$eol'
        '$indent  super.dispose();$eol'
        '$indent}';

    // Lifecycle methods read best right before `build`.
    final build = methods
        .where((method) => method.name.lexeme == 'build')
        .firstOrNull;
    await builder.addDartFileEdit(file, (builder) {
      if (build != null) {
        final indent = utils.getLinePrefix(build.offset);
        builder.addSimpleInsertion(
          build.offset,
          '${method(indent)}$eol$eol$indent',
        );
      } else {
        final classIndent = utils.getLinePrefix(classBody.parent!.offset);
        final indent = '$classIndent  ';
        builder.addSimpleInsertion(
          classBody.rightBracket.offset,
          '$eol$indent${method(indent)}$eol$classIndent',
        );
      }
    });
  }

  bool _isSuperDispose(Statement statement) {
    if (statement is! ExpressionStatement) return false;
    final expression = statement.expression;
    return expression is MethodInvocation &&
        expression.target is SuperExpression &&
        expression.methodName.name == 'dispose';
  }
}
