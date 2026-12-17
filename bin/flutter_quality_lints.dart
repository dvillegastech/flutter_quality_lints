import 'dart:io';

import 'package:flutter_quality_lints/src/cli/runner.dart';

Future<void> main(List<String> arguments) async {
  exitCode = await runCli(arguments);
}
