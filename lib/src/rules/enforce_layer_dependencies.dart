import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:path/path.dart' as p;

import '../config.dart';
import '../rule_doc.dart';

/// The layers of a clean architecture project, recognized by folder name.
enum ArchitectureLayer {
  presentation,
  domain,
  data;

  /// The folder names that identify the layer according to [config].
  Set<String> folders(QualityConfig config) => switch (this) {
    presentation => config.presentationFolders,
    domain => config.domainFolders,
    data => config.dataFolders,
  };

  /// The layers this layer must not import.
  Set<ArchitectureLayer> get forbidden => switch (this) {
    domain => {data, presentation},
    data => {presentation},
    presentation => {},
  };

  /// The layer of the file at [path], taken from the first folder under
  /// `lib/` that is named after a layer.
  static ArchitectureLayer? ofPath(
    String path, [
    QualityConfig config = QualityConfig.defaults,
  ]) {
    final segments = path.replaceAll(r'\', '/').split('/');
    final libIndex = segments.lastIndexOf('lib');
    for (final segment in segments.skip(libIndex + 1)) {
      for (final layer in values) {
        if (layer.folders(config).contains(segment)) return layer;
      }
    }
    return null;
  }
}

/// Reports imports that point from an inner layer to an outer one.
class EnforceLayerDependencies extends AnalysisRule {
  EnforceLayerDependencies() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'enforce_layer_dependencies',
    'The {0} layer must not depend on the {1} layer.',
    correctionMessage:
        'Try depending on an abstraction declared in the {0} layer instead.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'enforce_layer_dependencies',
    category: RuleCategory.architecture,
    summary:
        'Reports imports that break the clean architecture dependency rule: '
        'domain must not import data or presentation, and data must not '
        'import presentation.',
    rationale:
        'The domain layer holds the business rules and has to stay '
        'independent of frameworks, databases and UI so it can be tested '
        'and reused. Once it imports a DTO or a widget, every change in '
        'those outer layers ripples inward. Layers are recognized by folder '
        'name: `domain`, `data`/`infrastructure` and `presentation`/`ui` by '
        'default (configurable), anywhere under `lib/`, so layer-first and '
        'feature-first layouts both work.',
    bad: '''
// lib/features/auth/domain/usecases/sign_in.dart
import '../../data/datasources/auth_api.dart';

class SignIn {
  SignIn(this._api);
  final AuthApi _api;
}''',
    good: '''
// lib/features/auth/domain/usecases/sign_in.dart
import '../repositories/auth_repository.dart';

class SignIn {
  SignIn(this._repository);
  final AuthRepository _repository; // implemented in the data layer
}''',
    howToFix:
        'If nothing from the import is actually used, delete the import. '
        'Otherwise do not just move the imported file. Invert the '
        'dependency: declare '
        'an abstract interface (repository, gateway) in the domain layer '
        'that exposes what the code needs using domain entities, make the '
        'data-layer class implement it, and inject the implementation from '
        'the composition root. If the import is for a DTO/model type, map '
        'it to a domain entity inside the data layer and use the entity '
        'here.',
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

  final AnalysisRule rule;
  final RuleContext context;
  final QualityConfig config;

  @override
  void visitImportDirective(ImportDirective node) {
    final unit = context.currentUnit ?? context.definingUnit;
    final currentPath = unit.file.path;
    final currentLayer = ArchitectureLayer.ofPath(currentPath, config);
    if (currentLayer == null || currentLayer.forbidden.isEmpty) return;

    final importedPath = _importedPath(node, currentPath);
    if (importedPath == null) return;
    final importedLayer = ArchitectureLayer.ofPath(importedPath, config);
    if (importedLayer == null) return;
    if (!currentLayer.forbidden.contains(importedLayer)) return;

    rule.reportAtNode(
      node.uri,
      arguments: [currentLayer.name, importedLayer.name],
    );
  }

  /// The path of the imported library when it belongs to the package under
  /// analysis, or `null` for SDK and third-party imports.
  String? _importedPath(ImportDirective node, String currentPath) {
    final uri = Uri.tryParse(node.uri.stringValue ?? '');
    if (uri == null) return null;

    if (!uri.hasScheme) {
      final posix = p.Context(style: p.Style.posix);
      final directory = posix.dirname(currentPath.replaceAll(r'\', '/'));
      return posix.normalize(posix.join(directory, uri.path));
    }

    if (uri.scheme != 'package' || uri.pathSegments.isEmpty) return null;
    final libraryUri = context.libraryElement?.uri;
    if (libraryUri == null || libraryUri.scheme != 'package') return null;
    if (libraryUri.pathSegments.first != uri.pathSegments.first) return null;
    return 'lib/${uri.pathSegments.skip(1).join('/')}';
  }
}
