import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

/// The packages Flutter's own classes are declared in.
///
/// It used to be only `package:flutter`, but the framework is being split:
/// Flutter 3.50 moved `ChangeNotifier`, `ValueNotifier` and `Listenable` to
/// `package:listen`, and Material and Cupertino are moving to packages of
/// their own.
const List<String> _flutterPackages = [
  'package:flutter/',
  'package:listen/',
  'package:material_ui/',
  'package:cupertino_ui/',
];

bool _isDeclaredIn(InterfaceElement element, String name, String? uriPrefix) {
  if (element.name != name) return false;
  final uri = element.library.uri.toString();
  return uriPrefix == null
      ? _flutterPackages.any(uri.startsWith)
      : uri.startsWith(uriPrefix);
}

extension QualityDartTypeExtension on DartType? {
  /// Whether this type is, or is a subtype of, the class [name] declared in
  /// one of Flutter's packages, or in a library whose URI starts with
  /// [uriPrefix] when it is given.
  bool isOrExtends(String name, {String? uriPrefix}) {
    final self = this;
    if (self is! InterfaceType) return false;
    return self.element.isOrExtends(name, uriPrefix: uriPrefix);
  }

  /// Whether this type is exactly the class [name] declared in one of
  /// Flutter's packages, or in a library whose URI starts with [uriPrefix]
  /// when it is given.
  bool isExactly(String name, {String? uriPrefix}) {
    final self = this;
    if (self is! InterfaceType) return false;
    return _isDeclaredIn(self.element, name, uriPrefix);
  }
}

extension QualityInterfaceElementExtension on InterfaceElement? {
  /// Whether this element is, or is a subtype of, the class [name] declared
  /// in one of Flutter's packages, or in a library whose URI starts with
  /// [uriPrefix] when it is given.
  bool isOrExtends(String name, {String? uriPrefix}) {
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
