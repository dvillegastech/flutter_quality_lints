import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// Makes an `async` lifecycle method synchronous by moving its body into a
/// separate `Future<void>` method that the lifecycle method calls.
class ExtractAsyncLifecycleWork extends ResolvedCorrectionProducer {
  ExtractAsyncLifecycleWork({required super.context});

  static const _kind = FixKind(
    'flutter_quality_lints.fix.extractAsyncLifecycleWork',
    DartFixKindPriority.standard,
    "Move the asynchronous work to '{0}'",
  );

  String _newName = '';

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => [_newName];

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final method = node.thisOrAncestorOfType<MethodDeclaration>();
    final classBody = method?.thisOrAncestorOfType<ClassDeclaration>()?.body;
    if (method == null || classBody == null) return;
    final body = method.body;
    final asyncKeyword = body.keyword;
    if (body is! BlockFunctionBody || asyncKeyword == null) return;

    final name = method.name.lexeme;
    _newName = '_${name}Async';
    final nameIsTaken = classBody.members.any(
      (member) => member is MethodDeclaration && member.name.lexeme == _newName,
    );
    if (nameIsTaken) return;

    final statements = body.block.statements;
    final superCall = statements
        .where((statement) => _isSuperCall(statement, name))
        .firstOrNull;
    // `super.x()` in the middle can't be kept in place by moving the rest.
    if (superCall != null &&
        superCall != statements.first &&
        superCall != statements.last) {
      return;
    }
    final moved = [
      for (final statement in statements)
        if (statement != superCall) statement,
    ];
    if (moved.isEmpty) return;

    final parameters = method.parameters;
    final parameterList = parameters == null
        ? '()'
        : utils.getNodeText(parameters).replaceAll('covariant ', '');
    final arguments = [
      for (final parameter in parameters?.parameters ?? <FormalParameter>[])
        ?parameter.name?.lexeme,
    ].join(', ');

    final eol = defaultEol;
    final indent = utils.getLinePrefix(method.offset);
    final inner = '$indent  ';
    final call = '$_newName($arguments);';
    final superText = superCall == null ? null : utils.getNodeText(superCall);
    final newBody = [
      if (superCall != null && superCall == statements.first) superText!,
      call,
      if (superCall != null && superCall != statements.first) superText!,
    ].map((line) => '$inner$line').join(eol);

    // Keep the moved statements exactly as written, comments included.
    final firstToken = moved.first.beginToken;
    final movedStart = utils.getLineThis(
      firstToken.precedingComments?.offset ?? firstToken.offset,
    );
    final movedText = utils.getText(movedStart, moved.last.end - movedStart);

    await builder.addDartFileEdit(file, (builder) {
      builder
        ..addDeletion(
          SourceRange(
            asyncKeyword.offset,
            body.block.leftBracket.offset - asyncKeyword.offset,
          ),
        )
        ..addSimpleReplacement(
          SourceRange(
            body.block.leftBracket.end,
            body.block.rightBracket.offset - body.block.leftBracket.end,
          ),
          '$eol$newBody$eol$indent',
        )
        ..addSimpleInsertion(
          method.end,
          '$eol$eol${indent}Future<void> $_newName$parameterList async {$eol'
          '$movedText$eol'
          '$indent}',
        );
    });
  }

  bool _isSuperCall(Statement statement, String name) {
    if (statement is! ExpressionStatement) return false;
    final expression = statement.expression;
    return expression is MethodInvocation &&
        expression.target is SuperExpression &&
        expression.methodName.name == name;
  }
}
