/// Entry point of the analyzer plugin.
///
/// The Dart analysis server imports this library and reads [plugin]; it is
/// not meant to be imported by applications.
library;

import 'src/plugin.dart';

/// The plugin instance loaded by the analysis server.
final plugin = FlutterQualityLintsPlugin();
