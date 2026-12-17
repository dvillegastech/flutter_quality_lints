import 'package:flutter_quality_lints/src/rules/prefer_stateless_widgets.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferStatelessWidgetsTest);
  });
}

@reflectiveTest
class PreferStatelessWidgetsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = PreferStatelessWidgets();
    super.setUp();
  }

  Future<void> test_reportsStateWithoutState() async {
    await expectLints(
      pageState(
        emptyBuild,
      ).replaceFirst('class _PageState', 'class [!_PageState!]'),
    );
  }

  Future<void> test_allowsFields() async {
    await expectNoLints(
      pageState(r'''
  int count = 0;
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_allowsSetState() async {
    await expectNoLints(
      pageState(r'''
  @override
  Widget build(BuildContext context) =>
      GestureDetector(onTap: () => setState(() {}));
'''),
    );
  }

  Future<void> test_allowsLifecycleOverrides() async {
    await expectNoLints(
      pageState(r'''
  @override
  void initState() {
    super.initState();
    fetch();
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_allowsMixins() async {
    await expectNoLints(
      pageState(r'''
  @override
  Widget build(BuildContext context) => const SizedBox();
''', mixins: 'with SingleTickerProviderStateMixin'),
    );
  }

  Future<void> test_allowsMountedChecks() async {
    await expectNoLints(
      pageState(r'''
  Future<void> _refresh() async {
    await fetch();
    if (!mounted) return;
    fetch();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(onTap: _refresh);
'''),
    );
  }
}
