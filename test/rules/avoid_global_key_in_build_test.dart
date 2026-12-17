import 'package:flutter_quality_lints/src/rules/avoid_global_key_in_build.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidGlobalKeyInBuildTest);
  });
}

@reflectiveTest
class AvoidGlobalKeyInBuildTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidGlobalKeyInBuild();
    super.setUp();
  }

  Future<void> test_reportsKeyCreatedInBuild() async {
    await expectLints(
      pageState(r'''
  @override
  Widget build(BuildContext context) {
    final key = [!GlobalKey()!];
    return SizedBox(key: key);
  }
'''),
    );
  }

  Future<void> test_reportsKeyCreatedInBuilderCallback() async {
    await expectLints(
      pageState(r'''
  @override
  Widget build(BuildContext context) =>
      Builder(builder: (context) => SizedBox(key: [!GlobalKey()!]));
'''),
    );
  }

  Future<void> test_allowsKeyStoredInField() async {
    await expectNoLints(
      pageState(r'''
  final _key = GlobalKey();

  @override
  Widget build(BuildContext context) => SizedBox(key: _key);
'''),
    );
  }

  Future<void> test_allowsKeyCreatedInEventHandler() async {
    await expectNoLints(
      pageState(r'''
  Key? _key;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _key = GlobalKey()),
    child: SizedBox(key: _key),
  );
'''),
    );
  }
}
