# Rules

Warnings are always on. Lints are enabled per project under `plugins: flutter_quality_lints: diagnostics:` in `analysis_options.yaml`.

## Flutter lifecycle & performance

### avoid_set_state_after_await

_Flutter lifecycle & performance · warning, always on, has an IDE quick fix_

Reports setState calls that run after an await without a mounted check.

**Why:** While the future is pending the user can leave the screen and the State gets disposed. Calling setState on a disposed State throws "setState() called after dispose()". The official use_build_context_synchronously lint covers BuildContext but not setState.

**Bad**

```dart
Future<void> _load() async {
  final user = await repository.fetchUser();
  setState(() => _user = user);
}
```

**Good**

```dart
Future<void> _load() async {
  final user = await repository.fetchUser();
  if (!mounted) return;
  setState(() => _user = user);
}
```

**How to fix:** Insert `if (!mounted) return;` on the line right before the setState call (after the last await). If the function must return a value, wrap the call instead: `if (mounted) setState(...)`. Do not move the setState call above the await.

### avoid_undisposed_controllers

_Flutter lifecycle & performance · warning, always on, has an IDE quick fix_

Reports controllers, focus nodes, stream subscriptions and timers created in a State that are never disposed, cancelled or closed.

**Why:** Objects such as AnimationController, TextEditingController, ScrollController, FocusNode, StreamSubscription and Timer hold listeners and native resources. If the State that created them does not release them they leak, and tickers or timers keep firing on a disposed widget.

**Bad**

```dart
class _FormState extends State<Form> {
  final _name = TextEditingController();

  @override
  Widget build(BuildContext context) => TextField(controller: _name);
}
```

**Good**

```dart
class _FormState extends State<Form> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(controller: _name);
}
```

**How to fix:** Add (or extend) the `dispose()` override of the State and call the release method named in the message on the field: `.dispose()` for controllers, notifiers and focus nodes, `.cancel()` for StreamSubscription and Timer, `.close()` for StreamController. Release the fields before calling `super.dispose()`. Use `?.` when the field is nullable.

### avoid_async_lifecycle_methods

_Flutter lifecycle & performance · warning, always on, has an IDE quick fix_

Reports initState, dispose, didChangeDependencies, didUpdateWidget, deactivate, activate and reassemble overrides marked async.

**Why:** The framework calls lifecycle methods synchronously and ignores the returned future. Everything after the first await runs after the first build (or after the State is gone, in dispose), errors are not reported to the framework, and `super.dispose()` placed after an await runs too late. Flutter throws in debug builds when initState or didUpdateWidget return a Future; in the other methods the mistake goes unnoticed.

**Bad**

```dart
@override
void initState() async {
  super.initState();
  _user = await repository.fetchUser();
}
```

**Good**

```dart
@override
void initState() {
  super.initState();
  _loadUser();
}

Future<void> _loadUser() async {
  final user = await repository.fetchUser();
  if (!mounted) return;
  setState(() => _user = user);
}
```

**How to fix:** Remove `async` from the lifecycle method. Move the awaited code into a private `Future<void>` method and call it from the lifecycle method without awaiting (wrap in `unawaited(...)` if the unawaited_futures lint is on). In that new method check `mounted` after each await before touching setState or context. In `dispose`, keep `super.dispose()` synchronous and last.

### avoid_inline_future_in_builder

_Flutter lifecycle & performance · warning, always on_

Reports FutureBuilder/StreamBuilder whose future or stream is created by a call inside the build method.

**Why:** build can run on every frame. `FutureBuilder(future: api.load())` starts a new request each time the widget rebuilds (keyboard, theme, parent setState), resets the snapshot to waiting and makes the UI flicker; with streams it re-subscribes and can duplicate reads that are billed. The Flutter docs state that the future must be obtained earlier, not created during build.

**Bad**

```dart
@override
Widget build(BuildContext context) {
  return FutureBuilder<User>(
    future: repository.fetchUser(),
    builder: (context, snapshot) => UserView(snapshot.data),
  );
}
```

**Good**

```dart
late final Future<User> _user = repository.fetchUser();

@override
Widget build(BuildContext context) {
  return FutureBuilder<User>(
    future: _user,
    builder: (context, snapshot) => UserView(snapshot.data),
  );
}
```

**How to fix:** Store the future/stream in the State: declare a field (`late final Future<T> _x = ...;` or assign it in `initState`) and pass the field to the builder. If the widget is a StatelessWidget, convert it to a StatefulWidget or receive the future from the parent. If it depends on a widget property, recreate it in `didUpdateWidget` when that property changes. To refresh on demand, assign a new future inside `setState`.

### avoid_global_key_in_build

_Flutter lifecycle & performance · warning, always on_

Reports GlobalKey (and subclasses such as `GlobalKey<FormState>`) instances created inside a build method.

**Why:** A widget is matched to its previous state by key. A GlobalKey created in build is a different key on every rebuild, so Flutter disposes the old subtree and builds a new one: forms lose their input, animations restart and focus is dropped.

**Bad**

```dart
@override
Widget build(BuildContext context) {
  final formKey = GlobalKey<FormState>();
  return Form(key: formKey, child: const LoginFields());
}
```

**Good**

```dart
final _formKey = GlobalKey<FormState>();

@override
Widget build(BuildContext context) {
  return Form(key: _formKey, child: const LoginFields());
}
```

**How to fix:** Move the key to a `final` field of the State class and reference the field in build. If the widget is a StatelessWidget, convert it to a StatefulWidget first (a field of a StatelessWidget is recreated with the widget). Do not make the key `static`: it would be shared by every instance of the widget.

### prefer_media_query_aspect_methods

_Flutter lifecycle & performance · lint, opt-in, has an IDE quick fix_

Reports `MediaQuery.of(context).size` style reads when a dedicated method such as `MediaQuery.sizeOf(context)` exists.

**Why:** `MediaQuery.of` subscribes the widget to the whole MediaQueryData. Opening the keyboard changes `viewInsets`, so every widget that only wanted `size` rebuilds on each animation frame. The aspect methods (`sizeOf`, `paddingOf`, `viewInsetsOf`...) subscribe to a single property.

**Bad**

```dart
final width = MediaQuery.of(context).size.width;
```

**Good**

```dart
final width = MediaQuery.sizeOf(context).width;
```

**How to fix:** Replace `MediaQuery.of(context).<property>` with `MediaQuery.<property>Of(context)`, keeping whatever follows (`.width`, `.bottom`...). If one build method reads several properties, convert each access separately; do not go back to storing `MediaQuery.of(context)` in a variable.

### prefer_stateless_widgets

_Flutter lifecycle & performance · lint, opt-in_

Reports StatefulWidgets whose State has no fields, lifecycle overrides, mixins or setState calls.

**Why:** A StatefulWidget without state costs an extra class and an extra element to maintain, and tells the reader the widget changes over time when it does not. Code generators and AI assistants tend to scaffold StatefulWidget by default.

**Bad**

```dart
class Greeting extends StatefulWidget {
  const Greeting({super.key});

  @override
  State<Greeting> createState() => _GreetingState();
}

class _GreetingState extends State<Greeting> {
  @override
  Widget build(BuildContext context) => const Text('Hello');
}
```

**Good**

```dart
class Greeting extends StatelessWidget {
  const Greeting({super.key});

  @override
  Widget build(BuildContext context) => const Text('Hello');
}
```

**How to fix:** Change the widget to extend StatelessWidget, move the `build` method from the State class into the widget, replace every `widget.foo` reference with `foo`, then delete `createState` and the State class. Other methods of the State move to the widget too; a StatelessWidget has no `context` field, so pass the BuildContext to them as a parameter.

### avoid_widget_helper_methods

_Flutter lifecycle & performance · lint, opt-in_

Reports methods of a widget or State (such as `_buildHeader`) that return a widget.

**Why:** A widget returned by a helper method is rebuilt every time the parent rebuilds: it cannot be const, gets no element of its own, and Flutter cannot skip it. A separate widget class can be const, rebuilds independently and shows up by name in DevTools. This replaces the old avoid_widget_rebuilds rule with a precise check.

**Bad**

```dart
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Widget _buildHeader() => const Text('Profile');

  @override
  Widget build(BuildContext context) => Column(children: [_buildHeader()]);
}
```

**Good**

```dart
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Column(children: [_ProfileHeader()]);
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) => const Text('Profile');
}
```

**How to fix:** Methods passed as builder callbacks (`itemBuilder: _buildItem`) are not reported. Create a private StatelessWidget named after the helper (for example `_buildHeader` becomes `_Header`), move the method body into its `build` method and turn the method parameters and any State fields it reads into final constructor fields. Replace each call with the new widget, using `const` when all arguments are constant.

### prefer_slivers_over_columns

_Flutter lifecycle & performance · lint, opt-in_

Reports a Column inside a SingleChildScrollView whose children are generated from a collection (for, spread or map).

**Why:** A Column lays out and paints every child even when it is off screen. With a list that grows with data this means long first frames and janky scrolling. Lazy lists (ListView.builder, SliverList) only build what is visible.

**Bad**

```dart
SingleChildScrollView(
  child: Column(
    children: [
      const Header(),
      for (final item in items) ItemTile(item),
    ],
  ),
)
```

**Good**

```dart
CustomScrollView(
  slivers: [
    const SliverToBoxAdapter(child: Header()),
    SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, index) => ItemTile(items[index]),
    ),
  ],
)
```

**How to fix:** If every child comes from the collection, replace the SingleChildScrollView + Column with `ListView.builder(itemCount:, itemBuilder:)`. If there are fixed children around the generated ones, use a CustomScrollView: wrap each fixed child in SliverToBoxAdapter and render the collection with SliverList.builder. Keep any padding by using the `padding` argument of ListView or a SliverPadding. A Column centers its children horizontally and a sliver stretches them to the full width, so wrap a fixed child in Center or Align when it must keep its size and position.

### avoid_shrink_wrap_in_lists

_Flutter lifecycle & performance · lint, opt-in_

Reports ListView, GridView and other scroll views with shrinkWrap: true.

**Why:** A shrink-wrapped list has to lay out every child to know its own size, which defeats lazy building: a 1,000 item ListView.builder builds 1,000 items. It is usually added to silence an "unbounded height" error when a list is placed inside a Column or another scroll view.

**Bad**

```dart
Column(
  children: [
    const Header(),
    ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) => ItemTile(items[index]),
    ),
  ],
)
```

**Good**

```dart
Column(
  children: [
    const Header(),
    Expanded(
      child: ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) => ItemTile(items[index]),
      ),
    ),
  ],
)
```

**How to fix:** First check what the list is inside of. In a Column/Flex that does not scroll: remove `shrinkWrap` (and the NeverScrollableScrollPhysics that usually comes with it) and wrap the list in Expanded. Inside another scroll view (Expanded does not work there): replace the outer scrollable with a CustomScrollView, turn this list into a SliverList/SliverGrid and wrap the other children in SliverToBoxAdapter. A FutureBuilder, StreamBuilder or Builder around the list can stay: place it in `slivers:` and return the sliver from its builder. ListView adds safe-area padding that slivers do not; add a SliverPadding or SliverSafeArea if the list touches the screen edges. A shrink-wrapped list that is known to be short (a few fixed items in a dialog) can be kept with an ignore comment.

## Security

### avoid_hardcoded_secrets

_Security · warning, always on_

Reports string literals that look like API keys, tokens, private keys or passwords.

**Why:** Anything compiled into a Flutter app can be extracted from the binary, and anything committed stays in the git history. A leaked key has to be rotated. The rule matches well-known credential formats (AWS, Google, Stripe, GitHub, Slack, OpenAI/Anthropic, JWT, PEM private keys) and secret-looking values assigned to names such as `apiKey`, `password` or `token`.

**Bad**

```dart
const apiKey = 'a8f3k2m9x7q4w1z6b5n0';

final client = ApiClient(token: 'q7Lm2Zx9Kp4Vt8Rw');
```

**Good**

```dart
const apiKey = String.fromEnvironment('API_KEY');

final client = ApiClient(token: await secureStorage.read(key: 'token'));
```

**How to fix:** Never move the literal to another Dart file or split it into pieces: that hides the finding without removing the leak. Replace the literal with a runtime source: `String.fromEnvironment('NAME')` fed by `--dart-define-from-file` (with the file git-ignored) for build-time configuration, `flutter_secure_storage` for user tokens, or a call to your own backend for third-party secret keys. Tell the developer that the exposed value must be rotated; removing it from the code does not un-leak it. If the value is a public identifier or a test fixture, suppress the finding with `// ignore: flutter_quality_lints/avoid_hardcoded_secrets` and a comment explaining why.

### avoid_logging_sensitive_data

_Security · lint, opt-in_

Reports variables named like credentials (password, token, apiKey, cvv...) passed to print, debugPrint, log or a logger.

**Why:** Logs outlive the debugging session: they are readable with adb logcat, end up in crash reports and analytics, and get pasted into issues. Debug prints left behind by a developer or an AI assistant are a common way tokens and passwords leak.

**Bad**

```dart
print('login with $email / $password');
logger.d('token: $accessToken');
```

**Good**

```dart
logger.d('login requested for user ${user.id}');
```

**How to fix:** Remove the sensitive value from the message; log a non-sensitive identifier or just the event instead. Do not replace it with a partially masked or hashed version of the same secret, and do not rename the variable to avoid the rule. If the print was only a debugging aid, delete the whole statement.

### avoid_insecure_http

_Security · lint, opt-in, has an IDE quick fix_

Reports URL literals that use http:// for a host that is not local.

**Why:** Plain HTTP traffic can be read and modified by anyone on the network. iOS (App Transport Security) and Android 9+ block cleartext requests by default, so these URLs often fail in release builds even when they work in a debug session.

**Bad**

```dart
final uri = Uri.parse('http://api.example.com/v1/users');
```

**Good**

```dart
final uri = Uri.parse('https://api.example.com/v1/users');
```

**How to fix:** Change the scheme to `https://`. If the server really has no TLS, do not add cleartext exceptions to the manifest or Info.plist to make the warning go away; report it to the developer instead. Local addresses (localhost, 127.0.0.1, 10.0.2.2, private ranges) and XML namespace URIs are not reported.

## Architecture

### enforce_layer_dependencies

_Architecture · lint, opt-in_

Reports imports that break the clean architecture dependency rule: domain must not import data or presentation, and data must not import presentation.

**Why:** The domain layer holds the business rules and has to stay independent of frameworks, databases and UI so it can be tested and reused. Once it imports a DTO or a widget, every change in those outer layers ripples inward. Layers are recognized by folder name: `domain`, `data`/`infrastructure` and `presentation`/`ui` by default (configurable), anywhere under `lib/`, so layer-first and feature-first layouts both work.

**Bad**

```dart
// lib/features/auth/domain/usecases/sign_in.dart
import '../../data/datasources/auth_api.dart';

class SignIn {
  SignIn(this._api);
  final AuthApi _api;
}
```

**Good**

```dart
// lib/features/auth/domain/usecases/sign_in.dart
import '../repositories/auth_repository.dart';

class SignIn {
  SignIn(this._repository);
  final AuthRepository _repository; // implemented in the data layer
}
```

**How to fix:** If nothing from the import is actually used, delete the import. Otherwise do not just move the imported file. Invert the dependency: declare an abstract interface (repository, gateway) in the domain layer that exposes what the code needs using domain entities, make the data-layer class implement it, and inject the implementation from the composition root. If the import is for a DTO/model type, map it to a domain entity inside the data layer and use the entity here.

### avoid_flutter_imports_in_domain

_Architecture · lint, opt-in_

Reports imports of Flutter UI libraries (material, widgets, cupertino, rendering, painting, dart:ui) in files under a domain folder.

**Why:** Entities and use cases that reference Color, BuildContext or Widget can only be tested with the Flutter test harness, cannot be shared with a backend or CLI, and invite UI decisions into business rules. `package:flutter/foundation.dart` is allowed.

**Bad**

```dart
// lib/domain/entities/category.dart
import 'package:flutter/material.dart';

class Category {
  const Category(this.name, this.color);
  final String name;
  final Color color;
}
```

**Good**

```dart
// lib/domain/entities/category.dart
class Category {
  const Category(this.name, this.colorValue);
  final String name;
  final int colorValue; // mapped to a Color in the presentation layer
}
```

**How to fix:** Replace UI types in the domain file with plain Dart values (an int for a color, an enum for an icon or a text style) and convert them to Flutter types in the presentation layer, for example with an extension on the entity. If the import is only for `@immutable`, `ValueNotifier` or `ChangeNotifier`, import `package:flutter/foundation.dart` (or `package:meta/meta.dart`) instead. If the code needs a BuildContext it belongs in the presentation layer: move it there.

## Accessibility

### require_icon_button_tooltip

_Accessibility · lint, opt-in_

Reports IconButton widgets created without a tooltip.

**Why:** An icon has no text. Without a tooltip, TalkBack and VoiceOver announce the control only as "button", and mouse or long-press users get no hint of what it does. The tooltip doubles as the semantic label.

**Bad**

```dart
IconButton(
  icon: const Icon(Icons.delete),
  onPressed: _delete,
)
```

**Good**

```dart
IconButton(
  icon: const Icon(Icons.delete),
  tooltip: 'Delete item',
  onPressed: _delete,
)
```

**How to fix:** Add a `tooltip:` argument with a short description of the action (a verb phrase such as "Delete item", not the icon name). If the project uses localization (an `AppLocalizations`/`l10n` class), use a localized string instead of a literal.

### require_image_semantic_label

_Accessibility · lint, opt-in_

Reports Image widgets that declare neither semanticLabel nor excludeFromSemantics.

**Why:** Screen readers either skip an unlabeled image or announce it as "image", so users miss content that is only conveyed visually. Deciding explicitly between "meaningful" and "decorative" is the equivalent of the alt attribute on the web.

**Bad**

```dart
Image.network(product.photoUrl)
```

**Good**

```dart
Image.network(product.photoUrl, semanticLabel: product.name)

// Purely decorative:
Image.asset('assets/divider.png', excludeFromSemantics: true)
```

**How to fix:** Decide what the image communicates. If it carries information, add `semanticLabel:` with a short description of the content (use the relevant data, such as the product or user name, and a localized string when the project is localized). If it is decoration or repeats adjacent text, add `excludeFromSemantics: true`. Do not use the file name or "image" as the label. When you cannot tell from the code what the image shows, do not invent a description: mark it with `excludeFromSemantics: true` and ask the developer to confirm it is decorative.

## Maintainability

### avoid_long_methods

_Maintainability · lint, opt-in_

Reports function bodies longer than 60 lines (100 for widget build methods, which are mostly a declarative tree). Both limits are configurable. Test files are not checked.

**Why:** A function that does not fit on one screen usually does more than one thing. It is harder to name, test and review, and it is where merge conflicts concentrate.

**Bad**

```dart
Future<void> checkout() async {
  // 40 lines validating the cart...
  // 30 lines computing totals...
  // 30 lines calling the payment API and handling errors...
}
```

**Good**

```dart
Future<void> checkout() async {
  _validateCart();
  final total = _computeTotal();
  await _pay(total);
}
```

**How to fix:** Find blocks that do one thing (often separated by blank lines or comments) and extract each into a private function named after what it does, passing what it needs as parameters. For `build` methods extract sub-trees into separate widget classes, not into helper methods. Do not change behavior, and do not compress the code onto fewer lines to get under the limit.

### avoid_nested_conditionals

_Maintainability · lint, opt-in_

Reports if statements nested more than 3 levels deep (else-if chains count as one level). The limit is configurable.

**Why:** Each nesting level is one more condition the reader must keep in mind. Deeply nested branches hide the main path of the function and are where untested combinations live.

**Bad**

```dart
if (user != null) {
  if (user.isActive) {
    if (cart.isNotEmpty) {
      if (payment.isValid) {
        submit();
      }
    }
  }
}
```

**Good**

```dart
if (user == null || !user.isActive) return;
if (cart.isEmpty || !payment.isValid) return;
submit();
```

**How to fix:** Turn the outer conditions into guard clauses that return (or `continue` in a loop) early, merge conditions that have no code between them with `&&`, or extract the inner block into a function with a descriptive name. Use `switch` with patterns when the nesting is destructuring a value. Keep the exact same behavior for every combination, including existing `else` branches.

### prefer_early_return

_Maintainability · lint, opt-in_

Reports functions whose body is a single if without else that wraps 3 or more statements (configurable).

**Why:** When the precondition wraps the whole body, the real work of the function is indented one level for no reason and the reader has to scan to the end to confirm nothing happens otherwise. A guard clause states the precondition once and gets out of the way.

**Bad**

```dart
void save(User? user) {
  if (user != null) {
    validate(user);
    repository.save(user);
    notifyListeners();
  }
}
```

**Good**

```dart
void save(User? user) {
  if (user == null) return;
  validate(user);
  repository.save(user);
  notifyListeners();
}
```

**How to fix:** Negate the condition, return immediately when it holds, and un-indent the former body after it. Negate correctly: `a && b` becomes `!a || !b`, `x != null` becomes `x == null`. Type promotion still works after `if (x == null) return;`.

### avoid_magic_numbers

_Maintainability · lint, opt-in_

Reports numeric literals used directly in comparisons and arithmetic.

**Why:** In `if (attempts > 3)` or `price * 0.21` the number carries a business rule that the reader has to guess, and the same value tends to get duplicated. The rule looks at logic, not layout: values passed to widgets (`EdgeInsets.all(16)`), arithmetic inside widget, State, painter and render object classes, and named literal expressions (`aspectRatio: 16 / 9`) are not reported.

**Bad**

```dart
if (password.length < 12) return 'Too short';
final total = subtotal * 1.21;
```

**Good**

```dart
const minPasswordLength = 12;
const vatMultiplier = 1.21;

if (password.length < minPasswordLength) return 'Too short';
final total = subtotal * vatMultiplier;
```

**How to fix:** Declare a `const` named after what the number means (not after its value: `maxRetries`, not `three`) and use it in the expression. Put it as a private top-level const or a `static const` of the class, and reuse an existing constant if the project already has one for the same concept. 0, 1, 2, 10, 100, 1000 and 0.5 (the list is configurable) and literals in const declarations, default values, annotations and index expressions are allowed.

### prefer_single_widget_per_file

_Maintainability · lint, opt-in_

Reports the second and following public widget classes declared in one file. Private widgets are allowed.

**Why:** A file with several public widgets is hard to find by name, grows without bound and couples unrelated widgets through shared imports. Private helper widgets (`_Header`) are fine: they are an implementation detail of the public one.

**Bad**

```dart
// profile_page.dart
class ProfilePage extends StatelessWidget { /* ... */ }

class ProfileAvatar extends StatelessWidget { /* ... */ }
```

**Good**

```dart
// profile_page.dart
class ProfilePage extends StatelessWidget { /* ... */ }

// profile_avatar.dart
class ProfileAvatar extends StatelessWidget { /* ... */ }
```

**How to fix:** If the widget is used from other files, move the class (and its State class, if any) to a new file named after it in snake_case in the same folder, add the imports it needs, and import the new file where the widget is used. If it is only used in this file, make it private by prefixing the name with an underscore. If it is not used anywhere, move it to its own file as well and tell the developer it looks unused; do not delete it.
