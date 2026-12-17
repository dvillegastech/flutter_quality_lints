import 'package:flutter_quality_lints/src/rules/avoid_undisposed_controllers.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidUndisposedControllersTest);
  });
}

@reflectiveTest
class AvoidUndisposedControllersTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = AvoidUndisposedControllers();
    super.setUp();
  }

  Future<void> test_reportsFieldInitializer() async {
    await expectLints(
      pageState(r'''
  final [!_name!] = TextEditingController();
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_reportsAssignmentInInitState() async {
    await expectLints(
      pageState(r'''
  late final AnimationController [!_controller!];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController();
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_reportsStreamSubscription() async {
    await expectLints(
      pageState(r'''
  StreamSubscription<int>? [!_subscription!];

  @override
  void initState() {
    super.initState();
    _subscription = ticks().listen((_) {});
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_reportsTimer() async {
    await expectLints(
      pageState(r'''
  final [!_timer!] = Timer(Duration.zero, () {});
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_reportsOnlyTheUndisposedField() async {
    await expectLints(
      pageState(r'''
  final _name = TextEditingController();
  final [!_email!] = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_allowsDisposedFields() async {
    await expectNoLints(
      pageState(r'''
  final _name = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _name.dispose();
    this._focus.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_allowsNullAwareCancel() async {
    await expectNoLints(
      pageState(r'''
  StreamSubscription<int>? _subscription;

  void start() {
    _subscription = ticks().listen((_) {});
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_allowsBorrowedController() async {
    await expectNoLints(
      pageState(r'''
  ScrollController? _scroll;

  void attach(ScrollController controller) {
    _scroll = controller;
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_allowsDisposeThroughNullAssertion() async {
    await expectNoLints(
      pageState(r'''
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController();
  }

  @override
  void dispose() {
    _controller!.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => const SizedBox();
'''),
    );
  }

  Future<void> test_ignoresClassesThatAreNotStates() async {
    await expectNoLints(r'''
import 'package:flutter/material.dart';

class Holder {
  final controller = TextEditingController();
}
''');
  }

  Future<void> test_reportsNotifiersFromTheListenPackage() async {
    final state = pageState('''
  final [!_cart!] = CartNotifier();
$emptyBuild''');
    await expectLints('''
import 'package:listen/listen.dart' as listen;

$state
class CartNotifier extends listen.ChangeNotifier {}
''');
  }
}
