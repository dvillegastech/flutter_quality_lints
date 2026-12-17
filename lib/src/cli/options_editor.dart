import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

import '../catalog.dart';
import '../version.dart';

/// The name of the plugin in the `plugins` section of the analysis options.
const String pluginName = 'flutter_quality_lints';

/// Whether the analysis options in [yaml] enable the plugin.
bool isPluginEnabled(String yaml) {
  try {
    final document = loadYaml(yaml);
    return document is YamlMap &&
        document['plugins'] is YamlMap &&
        (document['plugins'] as YamlMap).containsKey(pluginName);
  } on YamlException {
    return false;
  }
}

/// Returns [yaml] (the content of an `analysis_options.yaml` file) with the
/// plugin enabled and the lints of [preset] turned on.
///
/// The rest of the file, including comments, is preserved. Lints that were
/// already configured by hand keep their value. When [path] is given the
/// plugin is loaded from that directory instead of from pub.dev.
String enablePlugin(String yaml, {required Preset preset, String? path}) {
  final source = yaml.trim().isEmpty ? '{}' : yaml;
  final editor = YamlEditor(source);
  final root = editor.parseAt([]);
  if (root is! YamlMap) {
    throw const FormatException(
      'analysis_options.yaml does not contain a YAML map.',
    );
  }

  final plugins = root['plugins'];
  final existing = plugins is YamlMap ? plugins[pluginName] : null;
  final existingDiagnostics = existing is YamlMap
      ? existing['diagnostics']
      : null;

  final diagnostics = <String, Object?>{
    if (existingDiagnostics is YamlMap)
      for (final entry in existingDiagnostics.entries)
        entry.key as String: entry.value,
  };
  for (final lint in preset.lints) {
    diagnostics.putIfAbsent(lint, () => true);
  }

  final config = <String, Object?>{
    if (path != null) 'path': path else 'version': '^$packageVersion',
    if (diagnostics.isNotEmpty) 'diagnostics': diagnostics,
  };

  if (plugins is YamlMap) {
    editor.update(['plugins', pluginName], config);
  } else {
    editor.update(['plugins'], {pluginName: config});
  }

  // Keep the new top-level section visually separate from the previous one.
  final result = editor.toString().replaceFirst(
    RegExp(r'(?<=[^\n])\nplugins:'),
    '\n\nplugins:',
  );
  return result.endsWith('\n') ? result : '$result\n';
}
