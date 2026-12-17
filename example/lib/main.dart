import 'package:flutter/material.dart';

import 'app.dart';
import 'injection.dart';

void main() {
  runApp(ShopApp(dependencies: Dependencies.create()));
}
