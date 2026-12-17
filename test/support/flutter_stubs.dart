import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart' show SourceEdit;
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';

/// Base class for rule tests that need Flutter types.
///
/// Registers a minimal stub of `package:flutter` so tests resolve real
/// `Widget`, `State`, `ChangeNotifier`... elements without depending on the
/// Flutter SDK.
abstract class FlutterRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    // Since Flutter 3.50, ChangeNotifier lives in `package:listen`.
    newPackage('listen').addFile('lib/listen.dart', '''
class ChangeNotifier {
  void dispose() {}
}
''');
    newPackage('flutter')
      ..addFile('lib/foundation.dart', _foundation)
      ..addFile('lib/widgets.dart', _widgets)
      ..addFile('lib/material.dart', _material);
    super.setUp();
  }

  /// Asserts that analyzing [annotated] reports the rule under test exactly
  /// at the ranges wrapped in `[!` and `!]` markers.
  ///
  /// When [path] (relative to the package `lib` folder) is given the code is
  /// analyzed as that file, which matters for path based rules.
  Future<void> expectLints(String annotated, {String? path}) async {
    final ranges = <(int, int)>[];
    final code = StringBuffer();
    var start = -1;
    for (var i = 0; i < annotated.length; i++) {
      if (annotated.startsWith('[!', i)) {
        start = code.length;
        i++;
      } else if (annotated.startsWith('!]', i)) {
        ranges.add((start, code.length - start));
        i++;
      } else {
        code.write(annotated[i]);
      }
    }
    final expected = [
      for (final (offset, length) in ranges) lint(offset, length),
    ];
    if (path == null) {
      await assertDiagnostics(code.toString(), expected);
    } else {
      final file = newFile('$testPackageLibPath/$path', code.toString());
      await assertDiagnosticsInFile(file.path, expected);
    }
  }

  /// Analyzes [annotated] (which must contain exactly one `[!...!]` marked
  /// finding of the rule under test), applies the quick fix created by
  /// [generator] to it and returns the resulting code.
  ///
  /// Returns `null` when the fix decides it does not apply.
  Future<String?> applyFix(
    String annotated,
    CorrectionProducer Function({required CorrectionProducerContext context})
    generator,
  ) async {
    await expectLints(annotated);
    final diagnostic = result.diagnostics.singleWhere(
      (diagnostic) => diagnostic.diagnosticCode.lowerCaseName == rule.name,
    );
    final library =
        await result.session.getResolvedLibrary(result.path)
            as ResolvedLibraryResult;
    final producer = generator(
      context: CorrectionProducerContext.createResolved(
        libraryResult: library,
        unitResult: result,
        diagnostic: diagnostic,
        selectionOffset: diagnostic.offset,
        selectionLength: diagnostic.length,
      ),
    );
    final builder = ChangeBuilder(session: result.session);
    await producer.compute(builder);
    final edits = builder.sourceChange.edits;
    if (edits.isEmpty) return null;
    return SourceEdit.applySequence(result.content, edits.single.edits);
  }

  /// Appends [section] (a `flutter_quality_lints:` block) to the
  /// `analysis_options.yaml` of the package under test.
  void configure(String section) {
    final options = getFile('$testPackageRootPath/analysis_options.yaml');
    newAnalysisOptionsYamlFile(
      testPackageRootPath,
      '${options.readAsStringSync()}\n$section',
    );
  }

  /// Asserts that analyzing [code] reports nothing.
  Future<void> expectNoLints(String code, {String? path}) =>
      expectLints(code, path: path);
}

/// A StatefulWidget called `Page` whose State is `_PageState` with the given
/// [members], plus a `fetch()` future and a `ticks()` stream.
String pageState(String members, {String mixins = ''}) =>
    '''
import 'dart:async';

import 'package:flutter/material.dart';

class Page extends StatefulWidget {
  const Page({super.key});

  @override
  State<Page> createState() => _PageState();
}

Future<int> fetch() async => 1;

Stream<int> ticks() async* {}

class _PageState extends State<Page> $mixins {
$members
}
''';

/// A `build` method that returns an empty widget.
const emptyBuild = '''
  @override
  Widget build(BuildContext context) => const SizedBox();
''';

const _foundation = r'''
typedef VoidCallback = void Function();

abstract class Listenable {}

class ChangeNotifier implements Listenable {
  void addListener(VoidCallback listener) {}
  void removeListener(VoidCallback listener) {}
  void notifyListeners() {}
  void dispose() {}
}

class ValueNotifier<T> extends ChangeNotifier {
  ValueNotifier(this.value);
  T value;
}

class Key {
  const Key(String value);
}
''';

const _widgets = r'''
import 'foundation.dart';
export 'foundation.dart';

abstract class BuildContext {
  bool get mounted;
}

abstract class Widget {
  const Widget({this.key});
  final Key? key;
}

abstract class StatelessWidget extends Widget {
  const StatelessWidget({super.key});
  Widget build(BuildContext context);
}

abstract class StatefulWidget extends Widget {
  const StatefulWidget({super.key});
  State createState();
}

abstract class State<T extends StatefulWidget> {
  T get widget => throw '';
  BuildContext get context => throw '';
  bool get mounted => true;
  void initState() {}
  void didChangeDependencies() {}
  void didUpdateWidget(covariant T oldWidget) {}
  void deactivate() {}
  void dispose() {}
  void setState(VoidCallback fn) {}
  Widget build(BuildContext context);
}

mixin SingleTickerProviderStateMixin<T extends StatefulWidget> on State<T> {}

class Text extends StatelessWidget {
  const Text(this.data, {super.key});
  final String data;
  @override
  Widget build(BuildContext context) => this;
}

class SizedBox extends StatelessWidget {
  const SizedBox({super.key, this.width, this.height, this.child});
  final double? width;
  final double? height;
  final Widget? child;
  @override
  Widget build(BuildContext context) => this;
}

class Column extends StatelessWidget {
  const Column({super.key, this.children = const []});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => this;
}

class Row extends StatelessWidget {
  const Row({super.key, this.children = const []});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => this;
}

enum Axis { horizontal, vertical }

abstract class CustomPainter {
  const CustomPainter();
}

class SingleChildScrollView extends StatelessWidget {
  const SingleChildScrollView({
    super.key,
    this.scrollDirection = Axis.vertical,
    this.child,
  });
  final Axis scrollDirection;
  final Widget? child;
  @override
  Widget build(BuildContext context) => this;
}

class Padding extends StatelessWidget {
  const Padding({super.key, this.child});
  final Widget? child;
  @override
  Widget build(BuildContext context) => this;
}

class Icon extends StatelessWidget {
  const Icon(this.icon, {super.key, this.semanticLabel});
  final Object? icon;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) => this;
}

class Builder extends StatelessWidget {
  const Builder({super.key, required this.builder});
  final Widget Function(BuildContext context) builder;
  @override
  Widget build(BuildContext context) => this;
}

class GestureDetector extends StatelessWidget {
  const GestureDetector({super.key, this.onTap, this.child});
  final VoidCallback? onTap;
  final Widget? child;
  @override
  Widget build(BuildContext context) => this;
}

class GlobalKey<T extends State<StatefulWidget>> extends Key {
  GlobalKey() : super('');
}

abstract class ScrollView extends StatelessWidget {
  const ScrollView({super.key, this.shrinkWrap = false});
  final bool shrinkWrap;
  @override
  Widget build(BuildContext context) => this;
}

class ListView extends ScrollView {
  const ListView({super.key, super.shrinkWrap, this.children = const []});
  const ListView.builder({
    super.key,
    super.shrinkWrap,
    int? itemCount,
    Widget? Function(BuildContext context, int index)? itemBuilder,
  }) : children = const [];
  final List<Widget> children;
}

class GridView extends ScrollView {
  const GridView({super.key, super.shrinkWrap});
}

class Size {
  const Size(this.width, this.height);
  final double width;
  final double height;
}

class EdgeInsets {
  const EdgeInsets.all(double value) : bottom = value;
  final double bottom;
}

class MediaQueryData {
  const MediaQueryData();
  Size get size => const Size(0, 0);
  EdgeInsets get padding => const EdgeInsets.all(0);
  EdgeInsets get viewInsets => const EdgeInsets.all(0);
  MediaQueryData copyWith() => this;
}

class MediaQuery extends StatelessWidget {
  const MediaQuery({super.key});
  static MediaQueryData of(BuildContext context) => const MediaQueryData();
  static Size sizeOf(BuildContext context) => const Size(0, 0);
  @override
  Widget build(BuildContext context) => this;
}

class AsyncSnapshot<T> {
  T? get data => null;
}

class FutureBuilder<T> extends StatelessWidget {
  const FutureBuilder({super.key, this.future, required this.builder});
  final Future<T>? future;
  final Widget Function(BuildContext context, AsyncSnapshot<T> snapshot)
  builder;
  @override
  Widget build(BuildContext context) => this;
}

class StreamBuilder<T> extends StatelessWidget {
  const StreamBuilder({super.key, this.stream, required this.builder});
  final Stream<T>? stream;
  final Widget Function(BuildContext context, AsyncSnapshot<T> snapshot)
  builder;
  @override
  Widget build(BuildContext context) => this;
}

class Image extends StatelessWidget {
  const Image.network(
    String src, {
    super.key,
    this.semanticLabel,
    this.excludeFromSemantics = false,
  });
  const Image.asset(
    String name, {
    super.key,
    this.semanticLabel,
    this.excludeFromSemantics = false,
  });
  final String? semanticLabel;
  final bool excludeFromSemantics;
  @override
  Widget build(BuildContext context) => this;
}

class TextEditingController extends ValueNotifier<String> {
  TextEditingController({String text = ''}) : super(text);
}

class ScrollController extends ChangeNotifier {}

class FocusNode extends ChangeNotifier {}

class AnimationController {
  AnimationController({Object? vsync, Duration? duration});
  void forward() {}
  void dispose() {}
}
''';

const _material = r'''
import 'widgets.dart';
export 'widgets.dart';

class IconButton extends StatelessWidget {
  const IconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.tooltip,
  });
  const IconButton.filled({
    super.key,
    required this.onPressed,
    required this.icon,
    this.tooltip,
  });
  final VoidCallback? onPressed;
  final Widget icon;
  final String? tooltip;
  @override
  Widget build(BuildContext context) => this;
}
''';
