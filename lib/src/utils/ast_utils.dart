import 'package:analyzer/dart/ast/ast.dart';

import 'flutter_types.dart';

extension QualityArgumentListExtension on ArgumentList {
  /// The named argument called [name], or `null` when it isn't passed.
  NamedArgument? named(String name) => arguments
      .whereType<NamedArgument>()
      .where((argument) => argument.name.lexeme == name)
      .firstOrNull;
}

final _builderName = RegExp(r'builder$', caseSensitive: false);

/// Whether [node] is evaluated every time the enclosing widget rebuilds.
///
/// That is the case for code directly inside a `build` method and inside
/// builder callbacks nested in it (`builder:`, `itemBuilder:`...), but not for
/// event handlers such as `onPressed`, which only run on user interaction.
bool runsOnEveryBuild(AstNode node) {
  for (AstNode? parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is FunctionExpression) {
      final owner = parent.parent;
      final isBuilder =
          owner is NamedArgument && _builderName.hasMatch(owner.name.lexeme);
      if (!isBuilder) return false;
    }
    if (parent is FunctionDeclaration) return false;
    if (parent is MethodDeclaration) {
      if (parent.name.lexeme != 'build') return false;
      final enclosingClass = parent.thisOrAncestorOfType<ClassDeclaration>();
      return enclosingClass != null &&
          (enclosingClass.isFlutterWidget || enclosingClass.isFlutterState);
    }
  }
  return false;
}
