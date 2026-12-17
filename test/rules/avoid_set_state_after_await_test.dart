import 'package:flutter_quality_lints/src/rules/avoid_set_state_after_await.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidSetStateAfterAwaitTest);
  });
}

const _prelude = '''
import 'package:flutter/widgets.dart';

class Page extends StatefulWidget {
  @override
  State<Page> createState() => _PageState();
}

Future<int> fetch() async => 1;
''';

@reflectiveTest
class AvoidSetStateAfterAwaitTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidSetStateAfterAwait();
    super.setUp();
  }

  String _state(String method) =>
      '''
$_prelude
class _PageState extends State<Page> {
  int value = 0;
$method
  @override
  Widget build(BuildContext context) => const Text('');
}
''';

  Future<void> test_reportsSetStateAfterAwait() async {
    final code = _state('''
  Future<void> load() async {
    final v = await fetch();
    setState(() => value = v);
  }
''');
    await assertDiagnostics(code, [lint(code.indexOf('setState'), 8)]);
  }

  Future<void> test_reportsWhenGuardIsBeforeTheAwait() async {
    final code = _state('''
  Future<void> load() async {
    if (!mounted) return;
    final v = await fetch();
    setState(() => value = v);
  }
''');
    await assertDiagnostics(code, [lint(code.indexOf('setState'), 8)]);
  }

  Future<void> test_reportsInsideAsyncClosure() async {
    final code = _state('''
  void load() {
    Future<void> run() async {
      final v = await fetch();
      setState(() => value = v);
    }
    run();
  }
''');
    await assertDiagnostics(code, [lint(code.indexOf('setState'), 8)]);
  }

  Future<void> test_allowsEarlyReturnGuard() async {
    await assertNoDiagnostics(
      _state('''
  Future<void> load() async {
    final v = await fetch();
    if (!mounted) return;
    setState(() => value = v);
  }
'''),
    );
  }

  Future<void> test_allowsEarlyReturnGuardInBlock() async {
    await assertNoDiagnostics(
      _state('''
  Future<void> load() async {
    final v = await fetch();
    if (!context.mounted) {
      return;
    }
    setState(() => value = v);
  }
'''),
    );
  }

  Future<void> test_allowsMountedBranch() async {
    await assertNoDiagnostics(
      _state('''
  Future<void> load() async {
    final v = await fetch();
    if (mounted) {
      setState(() => value = v);
    }
  }
'''),
    );
  }

  Future<void> test_allowsSetStateBeforeAwait() async {
    await assertNoDiagnostics(
      _state('''
  Future<void> load() async {
    setState(() => value = -1);
    await fetch();
  }
'''),
    );
  }

  Future<void> test_allowsSynchronousMethod() async {
    await assertNoDiagnostics(
      _state('''
  void increment() {
    setState(() => value++);
  }
'''),
    );
  }

  Future<void> test_ignoresAwaitInsideNestedClosure() async {
    await assertNoDiagnostics(
      _state('''
  Future<void> load() async {
    Future<void> other() async {
      await fetch();
    }
    setState(() => value = 1);
    other();
  }
'''),
    );
  }
}
