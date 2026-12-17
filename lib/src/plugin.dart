import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'catalog.dart';
import 'fixes/add_dispose_call.dart';
import 'fixes/add_mounted_check.dart';
import 'fixes/extract_async_lifecycle_work.dart';
import 'fixes/use_https.dart';
import 'fixes/use_media_query_aspect.dart';
import 'rules/avoid_async_lifecycle_methods.dart';
import 'rules/avoid_insecure_http.dart';
import 'rules/avoid_set_state_after_await.dart';
import 'rules/avoid_undisposed_controllers.dart';
import 'rules/prefer_media_query_aspect_methods.dart';

/// The analyzer plugin of the package.
///
/// Rules documented as enabled by default are registered as warnings; the
/// rest are lints that have to be enabled under `plugins:` in
/// `analysis_options.yaml`.
class FlutterQualityLintsPlugin extends Plugin {
  @override
  String get name => 'flutter_quality_lints';

  @override
  void register(PluginRegistry registry) {
    for (final entry in allRules) {
      final rule = entry.create();
      if (entry.doc.enabledByDefault) {
        registry.registerWarningRule(rule);
      } else {
        registry.registerLintRule(rule);
      }
    }

    registry
      ..registerFixForRule(AvoidSetStateAfterAwait.code, AddMountedCheck.new)
      ..registerFixForRule(AvoidInsecureHttp.code, UseHttps.new)
      ..registerFixForRule(AvoidUndisposedControllers.code, AddDisposeCall.new)
      ..registerFixForRule(
        AvoidAsyncLifecycleMethods.code,
        ExtractAsyncLifecycleWork.new,
      )
      ..registerFixForRule(
        PreferMediaQueryAspectMethods.code,
        UseMediaQueryAspect.new,
      );
  }
}
