import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';

import '../rules/prefer_media_query_aspect_methods.dart';

/// Replaces `MediaQuery.of(context).size` with `MediaQuery.sizeOf(context)`.
class UseMediaQueryAspect extends ResolvedCorrectionProducer {
  UseMediaQueryAspect({required super.context});

  static const _kind = FixKind(
    'flutter_quality_lints.fix.useMediaQueryAspect',
    DartFixKindPriority.standard,
    "Use 'MediaQuery.{0}Of'",
  );

  String _aspect = '';

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.acrossSingleFile;

  @override
  List<String> get fixArguments => [_aspect];

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final access = node.thisOrAncestorOfType<PropertyAccess>();
    if (access == null) return;
    final invocation = PreferMediaQueryAspectMethods.mediaQueryOf(access);
    if (invocation == null) return;

    _aspect = access.propertyName.name;
    final arguments = utils.getNodeText(invocation.argumentList);
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(
        range.node(access),
        'MediaQuery.${_aspect}Of$arguments',
      );
    });
  }
}
