import 'package:flutter_quality_lints/src/rules/avoid_async_lifecycle_methods.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidAsyncLifecycleMethodsTest);
  });
}

@reflectiveTest
class AvoidAsyncLifecycleMethodsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidAsyncLifecycleMethods();
    super.setUp();
  }

  Future<void> test_reportsAsyncInitState() async {
    await expectLints(
      pageState(r'''
  @override
  void initState() [!async!] {
    super.initState();
    await fetch();
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_reportsAsyncDispose() async {
    await expectLints(
      pageState(r'''
  @override
  void dispose() [!async!] {
    await fetch();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_allowsSynchronousLifecycle() async {
    await expectNoLints(
      pageState(r'''
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await fetch();
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_ignoresClassesThatAreNotStates() async {
    await expectNoLints(r'''
class Service {
  Future<void> initState() async {}

  Future<void> dispose() async {}
}
''');
  }
}
