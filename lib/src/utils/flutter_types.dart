import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

bool _isDeclaredIn(InterfaceElement element, String name, String uriPrefix) =>
    element.name == name &&
    element.library.uri.toString().startsWith(uriPrefix);

extension QualityDartTypeExtension on DartType? {
  /// Whether this type is, or is a subtype of, the class [name] declared in a
  /// library whose URI starts with [uriPrefix].
  bool isOrExtends(String name, {String uriPrefix = 'package:flutter/'}) {
    final self = this;
    if (self is! InterfaceType) return false;
    return self.element.isOrExtends(name, uriPrefix: uriPrefix);
  }

  /// Whether this type is exactly the class [name] declared in a library whose
  /// URI starts with [uriPrefix].
  bool isExactly(String name, {String uriPrefix = 'package:flutter/'}) {
    final self = this;
    if (self is! InterfaceType) return false;
    return _isDeclaredIn(self.element, name, uriPrefix);
  }
}

extension QualityInterfaceElementExtension on InterfaceElement? {
  /// Whether this element is, or is a subtype of, the class [name] declared
  /// in a library whose URI starts with [uriPrefix].
  bool isOrExtends(String name, {String uriPrefix = 'package:flutter/'}) {
    final self = this;
    if (self == null) return false;
    if (_isDeclaredIn(self, name, uriPrefix)) return true;
    return self.allSupertypes.any(
      (type) => _isDeclaredIn(type.element, name, uriPrefix),
    );
  }
}

extension QualityClassDeclarationExtension on ClassDeclaration {
  /// Whether this class is a subclass of Flutter's `State`.
  bool get isFlutterState =>
      declaredFragment?.element.isOrExtends('State') ?? false;

  /// Whether this class is a subclass of Flutter's `Widget`.
  bool get isFlutterWidget =>
      declaredFragment?.element.isOrExtends('Widget') ?? false;
}

/// Whether [node] is annotated with `@override`.
bool hasOverrideAnnotation(Declaration node) =>
    node.metadata.any((annotation) => annotation.name.name == 'override');
