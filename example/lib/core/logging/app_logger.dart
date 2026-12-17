import 'package:flutter/foundation.dart';

class AppLogger {
  const AppLogger();

  void d(String message) => debugPrint('[debug] $message');

  void e(String message) => debugPrint('[error] $message');
}
