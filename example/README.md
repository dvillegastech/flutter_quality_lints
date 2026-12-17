# Quality Playground

A small shop app (sign in, catalog, cart, checkout) written the way a lot of
real Flutter code gets written, quality problems included. It triggers every
rule of `flutter_quality_lints` at least once, so you can try the analyzer
plugin, the quick fixes, the CLI and the agent skill on something that runs.

The app works: the problems are the kind that pass a quick manual test.

```bash
cd example
flutter pub get
flutter run -d chrome   # password: flutter
```

Only the web platform is checked in. Run `flutter create .` to add others.

## What is wrong with it

```bash
dart run flutter_quality_lints analyze
```

reports 32 findings. Use `dart analyze` or your IDE to see the same
diagnostics next to the official lints (`flutter analyze` does not print
plugin diagnostics).

| File | Rules |
| --- | --- |
| `core/config/app_config.dart` | `avoid_hardcoded_secrets`, `avoid_insecure_http` |
| `core/network/api_client.dart` | `avoid_logging_sensitive_data` |
| `features/auth/domain/usecases/sign_in.dart` | `enforce_layer_dependencies` (domain → data) |
| `features/auth/data/repositories/auth_repository_impl.dart` | `enforce_layer_dependencies` (data → presentation) |
| `features/auth/presentation/pages/login_page.dart` | `avoid_async_lifecycle_methods`, `avoid_undisposed_controllers`, `avoid_set_state_after_await`, `require_icon_button_tooltip` |
| `features/catalog/domain/entities/product.dart` | `avoid_flutter_imports_in_domain` |
| `features/catalog/presentation/pages/catalog_page.dart` | `avoid_inline_future_in_builder`, `avoid_global_key_in_build`, `avoid_widget_helper_methods`, `prefer_media_query_aspect_methods`, `prefer_slivers_over_columns`, `avoid_shrink_wrap_in_lists` |
| `features/catalog/presentation/pages/product_detail_page.dart` | `prefer_stateless_widgets` |
| `features/catalog/presentation/widgets/product_card.dart` | `prefer_single_widget_per_file`, `require_image_semantic_label` |
| `features/cart/domain/services/checkout_service.dart` | `avoid_long_methods`, `avoid_nested_conditionals`, `avoid_magic_numbers`, `prefer_early_return` |
| `features/cart/presentation/pages/cart_page.dart` | none: a clean page to compare with |

Two of them are visible when you run the app. Type in the search box of the
catalog: the list flashes a spinner on every keystroke, because the
`FutureBuilder` creates its future in `build`
(`avoid_inline_future_in_builder`) and each rebuild fetches the catalog
again. And the debug console prints the password you signed in with
(`avoid_logging_sensitive_data`).

## Things to try

### 1. Read why a rule exists

```bash
dart run flutter_quality_lints explain avoid_inline_future_in_builder
```

### 2. Quick fixes in the IDE

Open the file, put the cursor on the diagnostic and open the quick fix menu
(`Ctrl+.` / `Cmd+.` in VS Code, `Alt+Enter` in Android Studio).

| Where | Quick fix |
| --- | --- |
| `login_page.dart`, the `setState` calls in `_submit` | Add `if (!mounted) return;` |
| `login_page.dart`, the `_email`, `_password` and `_passwordFocus` fields | Call `dispose()` in `dispose()` (creates the method the first time) |
| `login_page.dart`, `didChangeDependencies() async` | Move the asynchronous work to `_didChangeDependenciesAsync` |
| `app_config.dart`, `baseUrl` | Use `https://` |
| `catalog_page.dart`, `MediaQuery.of(context).size` | Use `MediaQuery.sizeOf` |

### 3. Thresholds

`analysis_options.yaml` lowers the limit of `avoid_long_methods` to 40 lines:

```yaml
flutter_quality_lints:
  avoid_long_methods:
    max_lines: 40
```

Remove the section (the default is 60) and `CheckoutService.summarize` stops
being reported. Add `avoid_nested_conditionals: {max_depth: 4}` and the
nesting finding goes away too.

### 4. Adopt the plugin without fixing everything first

```bash
dart run flutter_quality_lints analyze --update-baseline
dart run flutter_quality_lints analyze          # No issues found. (32 known findings hidden…)
```

Now add a new problem, for example `final token = 'abc12345xyz';` in any
function under `lib/`, and run `analyze` again: only the new finding is
reported. `--no-baseline` shows everything. Delete
`flutter_quality_lints_baseline.json` when you are done.

### 5. Only what you changed

```bash
dart run flutter_quality_lints analyze --changed              # uncommitted work
dart run flutter_quality_lints analyze --changed --base main  # the whole branch
```

### 6. Let your coding agent fix it

```bash
dart run flutter_quality_lints agent                    # Claude Code skill
dart run flutter_quality_lints agent --target agents-md # AGENTS.md for other agents
```

Then ask the agent, for example:

> Fix the code quality findings in lib/features/auth.

It runs `analyze --format json`, applies the documented fix of each rule,
re-runs the analysis and runs `flutter test`. The tests in `test/` cover the
checkout rules and the main flow of the app, so a refactor that changes
behavior is caught.

### 7. Start over

```bash
git restore . && git clean -fd .
```
