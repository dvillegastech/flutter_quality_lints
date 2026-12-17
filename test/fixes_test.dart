import 'package:flutter_quality_lints/src/fixes/add_dispose_call.dart';
import 'package:flutter_quality_lints/src/fixes/add_mounted_check.dart';
import 'package:flutter_quality_lints/src/fixes/extract_async_lifecycle_work.dart';
import 'package:flutter_quality_lints/src/fixes/use_https.dart';
import 'package:flutter_quality_lints/src/fixes/use_media_query_aspect.dart';
import 'package:flutter_quality_lints/src/rules/avoid_async_lifecycle_methods.dart';
import 'package:flutter_quality_lints/src/rules/avoid_insecure_http.dart';
import 'package:flutter_quality_lints/src/rules/avoid_set_state_after_await.dart';
import 'package:flutter_quality_lints/src/rules/avoid_undisposed_controllers.dart';
import 'package:flutter_quality_lints/src/rules/prefer_media_query_aspect_methods.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AddMountedCheckTest);
    defineReflectiveTests(UseHttpsTest);
    defineReflectiveTests(UseMediaQueryAspectTest);
    defineReflectiveTests(AddDisposeCallTest);
    defineReflectiveTests(ExtractAsyncLifecycleWorkTest);
  });
}

/// The members of `_PageState` in [code], which is all a fix test compares.
String members(String code) {
  const marker = 'class _PageState extends State<Page>  {\n';
  final start = code.indexOf(marker) + marker.length;
  return code.substring(start, code.lastIndexOf('}'));
}

@reflectiveTest
class AddMountedCheckTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidSetStateAfterAwait();
    super.setUp();
  }

  Future<void> test_insertsGuardBeforeSetState() async {
    final fixed = await applyFix(
      pageState('''
  int value = 0;

  Future<void> load() async {
    final v = await fetch();
    [!setState!](() => value = v);
  }
$emptyBuild'''),
      AddMountedCheck.new,
    );
    expect(members(fixed!), '''
  int value = 0;

  Future<void> load() async {
    final v = await fetch();
    if (!mounted) return;
    setState(() => value = v);
  }
$emptyBuild
''');
  }

  Future<void> test_isNotOfferedWhenTheFunctionReturnsAValue() async {
    final fixed = await applyFix(
      pageState('''
  int value = 0;

  Future<int> load() async {
    final v = await fetch();
    [!setState!](() => value = v);
    return v;
  }
$emptyBuild'''),
      AddMountedCheck.new,
    );
    expect(fixed, isNull);
  }
}

@reflectiveTest
class UseHttpsTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidInsecureHttp();
    super.setUp();
  }

  Future<void> test_replacesTheScheme() async {
    expect(
      await applyFix(
        "const url = [!'http://api.example.com/v1'!];\n",
        UseHttps.new,
      ),
      "const url = 'https://api.example.com/v1';\n",
    );
  }

  Future<void> test_replacesTheSchemeOfInterpolatedStrings() async {
    expect(
      await applyFix(
        r'''String f(String id) => [!"http://api.example.com/$id"!];''',
        UseHttps.new,
      ),
      r'''String f(String id) => "https://api.example.com/$id";''',
    );
  }

  Future<void> test_replacesTheSchemeOfRawStrings() async {
    expect(
      await applyFix(
        "const url = [!r'http://api.example.com'!];\n",
        UseHttps.new,
      ),
      "const url = r'https://api.example.com';\n",
    );
  }
}

@reflectiveTest
class UseMediaQueryAspectTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = PreferMediaQueryAspectMethods();
    super.setUp();
  }

  Future<void> test_usesTheAspectMethod() async {
    const prelude = "import 'package:flutter/widgets.dart';\n\n";
    expect(
      await applyFix(
        '${prelude}double f(BuildContext context) =>\n'
        '    [!MediaQuery.of(context).size!].width;\n',
        UseMediaQueryAspect.new,
      ),
      '${prelude}double f(BuildContext context) =>\n'
      '    MediaQuery.sizeOf(context).width;\n',
    );
  }
}

@reflectiveTest
class AddDisposeCallTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidUndisposedControllers();
    super.setUp();
  }

  Future<void> test_createsDisposeBeforeBuild() async {
    final fixed = await applyFix(
      pageState('''
  final [!_name!] = TextEditingController();

  /// Builds the page.
$emptyBuild'''),
      AddDisposeCall.new,
    );
    expect(members(fixed!), '''
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Builds the page.
$emptyBuild
''');
  }

  Future<void> test_addsToExistingDisposeBeforeSuper() async {
    final fixed = await applyFix(
      pageState('''
  final _name = TextEditingController();
  StreamSubscription<int>? [!_subscription!];

  void start() {
    _subscription = ticks().listen((_) {});
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }
$emptyBuild'''),
      AddDisposeCall.new,
    );
    expect(
      members(fixed!),
      contains('''
  @override
  void dispose() {
    _name.dispose();
    _subscription?.cancel();
    super.dispose();
  }
'''),
    );
  }

  Future<void> test_createsDisposeAtTheEndWithoutBuild() async {
    final fixed = await applyFix('''
import 'package:flutter/widgets.dart';

abstract class Base<T extends StatefulWidget> extends State<T> {
  final [!focus!] = FocusNode();
}
''', AddDisposeCall.new);
    expect(fixed, '''
import 'package:flutter/widgets.dart';

abstract class Base<T extends StatefulWidget> extends State<T> {
  final focus = FocusNode();

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }
}
''');
  }
}

@reflectiveTest
class ExtractAsyncLifecycleWorkTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidAsyncLifecycleMethods();
    super.setUp();
  }

  Future<void> test_movesTheWorkAfterSuperInitState() async {
    final fixed = await applyFix(
      pageState('''
  int value = 0;

  @override
  void initState() [!async!] {
    super.initState();
    // Load the first page.
    value = await fetch();
  }
$emptyBuild'''),
      ExtractAsyncLifecycleWork.new,
    );
    expect(members(fixed!), '''
  int value = 0;

  @override
  void initState() {
    super.initState();
    _initStateAsync();
  }

  Future<void> _initStateAsync() async {
    // Load the first page.
    value = await fetch();
  }
$emptyBuild
''');
  }

  Future<void> test_keepsSuperDisposeLast() async {
    final fixed = await applyFix(
      pageState('''
  @override
  void dispose() [!async!] {
    await fetch();
    super.dispose();
  }
$emptyBuild'''),
      ExtractAsyncLifecycleWork.new,
    );
    expect(members(fixed!), '''
  @override
  void dispose() {
    _disposeAsync();
    super.dispose();
  }

  Future<void> _disposeAsync() async {
    await fetch();
  }
$emptyBuild
''');
  }

  Future<void> test_passesParametersThrough() async {
    final fixed = await applyFix(
      pageState('''
  @override
  void didUpdateWidget(covariant Page oldWidget) [!async!] {
    super.didUpdateWidget(oldWidget);
    await fetch();
  }
$emptyBuild'''),
      ExtractAsyncLifecycleWork.new,
    );
    expect(
      members(fixed!),
      contains('''
  void didUpdateWidget(covariant Page oldWidget) {
    super.didUpdateWidget(oldWidget);
    _didUpdateWidgetAsync(oldWidget);
  }

  Future<void> _didUpdateWidgetAsync(Page oldWidget) async {
    await fetch();
  }
'''),
    );
  }

  Future<void> test_isNotOfferedWhenTheNameIsTaken() async {
    final fixed = await applyFix(
      pageState('''
  @override
  void initState() [!async!] {
    super.initState();
    await fetch();
  }

  void _initStateAsync() {}
$emptyBuild'''),
      ExtractAsyncLifecycleWork.new,
    );
    expect(fixed, isNull);
  }
}
