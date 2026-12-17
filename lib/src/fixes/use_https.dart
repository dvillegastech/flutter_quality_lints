import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// Replaces the `http://` scheme of a URL literal with `https://`.
class UseHttps extends ResolvedCorrectionProducer {
  UseHttps({required super.context});

  static const _kind = FixKind(
    'flutter_quality_lints.fix.useHttps',
    DartFixKindPriority.standard,
    "Use 'https://'",
  );

  static const _scheme = 'http://';

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.acrossSingleFile;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final literal = node.thisOrAncestorOfType<SingleStringLiteral>();
    final int contentsOffset;
    final String value;
    if (literal is SimpleStringLiteral) {
      contentsOffset = literal.contentsOffset;
      value = literal.value;
    } else if (literal is StringInterpolation &&
        literal.elements.first is InterpolationString) {
      final first = literal.elements.first as InterpolationString;
      contentsOffset = first.contentsOffset;
      value = first.value;
    } else {
      return;
    }
    if (!value.toLowerCase().startsWith(_scheme)) return;

    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(
        SourceRange(contentsOffset, _scheme.length),
        'https://',
      );
    });
  }
}
