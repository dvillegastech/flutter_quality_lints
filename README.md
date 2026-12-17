# Flutter Quality Lints

Static analysis for Flutter apps that catches what the official lints don't:
State lifecycle bugs, leaked controllers, hardcoded secrets, broken layer
boundaries and accessibility gaps — and tells you, or your AI coding agent,
exactly how to fix each one.

- **22 rules** that run inside the Dart analysis server, so they show up live
  in VS Code, Android Studio and IntelliJ and in `dart analyze`.
- **IDE quick fixes** for the mechanical ones.
- **A CLI** with a JSON report made for automation and CI, a baseline to
  adopt it in an existing codebase and a mode that only looks at what changed.
- **Configurable thresholds** in `analysis_options.yaml`.
- **An agent skill** that teaches Claude Code, Codex, Cursor, Gemini CLI or any
  other coding agent to find and fix the findings the right way.

Built on the official [analyzer plugin system][plugins] (no `custom_lint`, no
extra daemon).

[plugins]: https://pub.dev/packages/analysis_server_plugin

## Requirements

Dart 3.10 or later (Flutter 3.38, the first release with analyzer plugins).

Developed with Flutter 3.47.7 (Dart 3.13.5). The test suite also passes
against the oldest supported `analyzer` (13.0), and CI runs it on Dart 3.10.

## Quick start

```bash
dart pub global activate flutter_quality_lints
```

Then, in your Flutter project:

```bash
flutter_quality_lints init
```

`init` adds the plugin to your `analysis_options.yaml` (keeping everything
else in the file) with the `recommended` preset. Restart the analysis server
in your IDE and the diagnostics appear as you type. From the terminal:

```bash
flutter_quality_lints analyze
```

```text
lib/features/cart/cart_page.dart
  17:9   warning  '_search' is created by this State but 'dispose()' is never called on it.  (avoid_undisposed_controllers)
  32:5   warning  'setState' is called after an 'await' without checking 'mounted'.  (avoid_set_state_after_await)
  45:11  info     This IconButton has no 'tooltip', so assistive technologies can't describe it.  (require_icon_button_tooltip)

3 issues (2 warnings, 1 infos) in 1 file.
```

Prefer a project dependency over a global tool? `dart pub add
dev:flutter_quality_lints` and run it as `dart run flutter_quality_lints`.

> **Use `dart analyze`, not `flutter analyze`.** In our testing with Flutter
> 3.47.7, `flutter analyze` does not print diagnostics that come from analyzer
> plugins, while `dart analyze` (which works fine in Flutter projects), the
> IDEs and this CLI do.

### Manual setup

`init` writes this for you; it is plain `analysis_options.yaml`:

```yaml
plugins:
  flutter_quality_lints:
    version: ^1.0.0
    diagnostics:
      prefer_media_query_aspect_methods: true
      prefer_stateless_widgets: true
      avoid_insecure_http: true
      # ...one line per opt-in rule you want
```

Rules marked **warning** below are always on once the plugin is listed. The
rest are opt-in lints: enable them one by one under `diagnostics`, or let a
preset do it:

| Preset | What it enables |
| --- | --- |
| `minimal` | Only the always-on warnings. |
| `recommended` (default) | Warnings plus the lints with a low false positive rate. |
| `strict` | Every rule, including the opinionated ones. |

```bash
flutter_quality_lints init --preset strict
```

Running `init` again never overrides a rule you configured by hand.

## Rules

Every rule is documented in [doc/rules.md](doc/rules.md) with the reason it
exists, a bad/good example and how to fix it. The same text is available
offline with `flutter_quality_lints explain <rule>`.

<!-- rules:start -->

**Flutter lifecycle & performance**

| Rule | Default | Quick fix | Reports |
| --- | :-: | :-: | --- |
| [`avoid_set_state_after_await`](doc/rules.md#avoid_set_state_after_await) | warning | yes | setState calls that run after an await without a mounted check. |
| [`avoid_undisposed_controllers`](doc/rules.md#avoid_undisposed_controllers) | warning | yes | controllers, focus nodes, stream subscriptions and timers created in a State that are never disposed, cancelled or closed. |
| [`avoid_async_lifecycle_methods`](doc/rules.md#avoid_async_lifecycle_methods) | warning | yes | initState, dispose, didChangeDependencies, didUpdateWidget, deactivate, activate and reassemble overrides marked async. |
| [`avoid_inline_future_in_builder`](doc/rules.md#avoid_inline_future_in_builder) | warning |  | FutureBuilder/StreamBuilder whose future or stream is created by a call inside the build method. |
| [`avoid_global_key_in_build`](doc/rules.md#avoid_global_key_in_build) | warning |  | GlobalKey (and subclasses such as `GlobalKey<FormState>`) instances created inside a build method. |
| [`prefer_media_query_aspect_methods`](doc/rules.md#prefer_media_query_aspect_methods) | opt-in | yes | `MediaQuery.of(context).size` style reads when a dedicated method such as `MediaQuery.sizeOf(context)` exists. |
| [`prefer_stateless_widgets`](doc/rules.md#prefer_stateless_widgets) | opt-in |  | StatefulWidgets whose State has no fields, lifecycle overrides, mixins or setState calls. |
| [`avoid_widget_helper_methods`](doc/rules.md#avoid_widget_helper_methods) | opt-in |  | methods of a widget or State (such as `_buildHeader`) that return a widget. |
| [`prefer_slivers_over_columns`](doc/rules.md#prefer_slivers_over_columns) | opt-in |  | a Column inside a SingleChildScrollView whose children are generated from a collection (for, spread or map). |
| [`avoid_shrink_wrap_in_lists`](doc/rules.md#avoid_shrink_wrap_in_lists) | opt-in |  | ListView, GridView and other scroll views with shrinkWrap: true. |

**Security**

| Rule | Default | Quick fix | Reports |
| --- | :-: | :-: | --- |
| [`avoid_hardcoded_secrets`](doc/rules.md#avoid_hardcoded_secrets) | warning |  | string literals that look like API keys, tokens, private keys or passwords. |
| [`avoid_logging_sensitive_data`](doc/rules.md#avoid_logging_sensitive_data) | opt-in |  | variables named like credentials (password, token, apiKey, cvv...) passed to print, debugPrint, log or a logger. |
| [`avoid_insecure_http`](doc/rules.md#avoid_insecure_http) | opt-in | yes | URL literals that use http:// for a host that is not local. |

**Architecture**

| Rule | Default | Quick fix | Reports |
| --- | :-: | :-: | --- |
| [`enforce_layer_dependencies`](doc/rules.md#enforce_layer_dependencies) | opt-in |  | imports that break the clean architecture dependency rule: domain must not import data or presentation, and data must not import presentation. |
| [`avoid_flutter_imports_in_domain`](doc/rules.md#avoid_flutter_imports_in_domain) | opt-in |  | imports of Flutter UI libraries (material, widgets, cupertino, rendering, painting, dart:ui) in files under a domain folder. |

**Accessibility**

| Rule | Default | Quick fix | Reports |
| --- | :-: | :-: | --- |
| [`require_icon_button_tooltip`](doc/rules.md#require_icon_button_tooltip) | opt-in |  | IconButton widgets created without a tooltip. |
| [`require_image_semantic_label`](doc/rules.md#require_image_semantic_label) | opt-in |  | Image widgets that declare neither semanticLabel nor excludeFromSemantics. |

**Maintainability**

| Rule | Default | Quick fix | Reports |
| --- | :-: | :-: | --- |
| [`avoid_long_methods`](doc/rules.md#avoid_long_methods) | opt-in |  | function bodies longer than 60 lines (100 for widget build methods, which are mostly a declarative tree). Both limits are configurable. Test files are not checked. |
| [`avoid_nested_conditionals`](doc/rules.md#avoid_nested_conditionals) | opt-in |  | if statements nested more than 3 levels deep (else-if chains count as one level). The limit is configurable. |
| [`prefer_early_return`](doc/rules.md#prefer_early_return) | opt-in |  | functions whose body is a single if without else that wraps 3 or more statements (configurable). |
| [`avoid_magic_numbers`](doc/rules.md#avoid_magic_numbers) | opt-in |  | numeric literals used directly in comparisons and arithmetic. |
| [`prefer_single_widget_per_file`](doc/rules.md#prefer_single_widget_per_file) | opt-in |  | the second and following public widget classes declared in one file. Private widgets are allowed. |

<!-- rules:end -->

### Thresholds

Rules with a limit read it from a `flutter_quality_lints` section of
`analysis_options.yaml`. Everything is optional; these are the defaults:

```yaml
flutter_quality_lints:
  avoid_long_methods:
    max_lines: 60
    max_build_lines: 100
  avoid_nested_conditionals:
    max_depth: 3
  prefer_early_return:
    min_statements: 3
  avoid_magic_numbers:
    allowed: [0, 1, 2, 10, 100, 1000, 0.5]
  # Folder names that identify each layer, for enforce_layer_dependencies
  # and avoid_flutter_imports_in_domain.
  enforce_layer_dependencies:
    presentation: [presentation, ui]
    domain: [domain]
    data: [data, infrastructure]
```

Restart the analysis server after changing it.

### Suppressing a finding

```dart
// ignore: flutter_quality_lints/avoid_hardcoded_secrets
const publishableKey = 'pk_live_...'; // public by design

// ignore_for_file: flutter_quality_lints/avoid_magic_numbers
```

## Adopting it in an existing project

Turning on a linter in a codebase that has never had it produces hundreds of
findings, and nobody fixes hundreds of findings. Record the current state as a
baseline instead:

```bash
flutter_quality_lints analyze --update-baseline
```

This writes `flutter_quality_lints_baseline.json`. Commit it. From then on
`analyze` hides those findings and reports only new ones, so the code stops
getting worse today and the old findings can be fixed at your own pace
(`--no-baseline` lists them). A finding is matched by file, rule and the text
of its line, not by line number, so editing other parts of a file does not
bring it back.

To look only at the files you touched:

```bash
flutter_quality_lints analyze --changed              # uncommitted work
flutter_quality_lints analyze --changed --base main  # everything on this branch
```

The baseline only affects this CLI. The IDE and `dart analyze` always show
every diagnostic.

## Try it

[`example/`](example) is a small shop app that triggers every rule, with a
guide to try the quick fixes, the thresholds, the baseline and the agent
workflow on it.

## Using it with an AI coding agent

Linters and coding agents are a good match: the analyzer is deterministic and
never misses a pattern it knows; the agent can do the refactor a quick fix
can't (extract a widget, invert a dependency, move a secret out of the code).
What the agent lacks is your project's standards and a definition of a
*correct* fix. This package gives it both.

```bash
flutter_quality_lints agent
```

writes an Agent Skill to
`.claude/skills/flutter-quality-lints/`:

- `SKILL.md` — when to run the analysis, the fix-verify loop, and the ground
  rules (fix the cause, no blanket `// ignore`, never "fix" a leaked secret by
  moving it, report what was left alone).
- `rules.md` — every rule with rationale, example and fix recipe.

Commit the folder. From then on, when you ask your agent to build a feature or
to "clean up this screen", it runs the analysis on the code it touched and
fixes the findings before telling you it's done.

| Option | Use it for |
| --- | --- |
| `--target skill` (default) | Agents that load skills on demand, such as Claude Code. |
| `--target agents-md` | Adds a section to `AGENTS.md`, the instructions file read by Codex, Cursor, Gemini CLI, Copilot and others. Existing content is kept. |
| `--target all` | Both. |
| `--skills-dir <dir>` | Agents that look for skills somewhere else, e.g. `.agents/skills`. |

### The JSON report

The agent (or your own script) gets everything it needs in one call:

```bash
flutter_quality_lints analyze --format json lib/features/cart
```

```json
{
  "summary": { "total": 1, "warnings": 1, "infos": 0, "files": 1,
               "byRule": { "avoid_set_state_after_await": 1 } },
  "findings": [
    {
      "rule": "avoid_set_state_after_await",
      "category": "flutter",
      "severity": "warning",
      "file": "lib/features/cart/cart_page.dart",
      "line": 32, "column": 5,
      "message": "'setState' is called after an 'await' without checking 'mounted'.",
      "hasQuickFix": true
    }
  ],
  "rules": {
    "avoid_set_state_after_await": {
      "rationale": "While the future is pending the user can leave the screen...",
      "howToFix": "Insert `if (!mounted) return;` on the line right before the setState call...",
      "bad": "...", "good": "..."
    }
  }
}
```

`rules` only contains the rules that were violated, so the report stays small.

## CLI reference

| Command | What it does |
| --- | --- |
| `init [--preset minimal\|recommended\|strict]` | Enables the plugin in `analysis_options.yaml`. |
| `analyze [paths]` | Runs `dart analyze` and reports the findings of the plugin. Exits with 1 when there are findings at or above `--fail-on`. |
| &nbsp;&nbsp;`--format text\|json\|markdown` | Output format. |
| &nbsp;&nbsp;`--fail-on info\|warning\|error\|never` | Lowest severity that fails the run. Default: `warning`. |
| &nbsp;&nbsp;`--rule <name>` | Only report this rule. Repeatable. |
| &nbsp;&nbsp;`--changed [--base <ref>]` | Only analyze the Dart files that changed in git since `--base` (default `HEAD`). |
| &nbsp;&nbsp;`--update-baseline` | Record the current findings in the baseline file. |
| &nbsp;&nbsp;`--no-baseline`, `--baseline-file <path>` | Ignore the baseline, or use another file. |
| &nbsp;&nbsp;`--all` | Include the diagnostics of the Dart analyzer and other lint packages. |
| `rules [--format text\|json\|markdown]` | Lists the rules. |
| `explain <rule>` | Prints the documentation of a rule. |
| `agent [--target skill\|agents-md\|all]` | Generates the instructions for AI agents. |

### CI

```yaml
# .github/workflows/quality.yml
- uses: subosito/flutter-action@v2
- run: flutter pub get
- run: dart pub global activate flutter_quality_lints
- run: flutter_quality_lints analyze --fail-on warning
```

With a committed baseline this fails only on new findings. Use
`--format markdown` to post the report as a pull request comment.

## Migrating from 0.9.x

1.0.0 is a rewrite. Versions up to 0.9.1 were built on `custom_lint`, and due
to a bug in the base visitor the rules never reported anything; the CLI
printed sample output instead of analyzing your code. Both are fixed by this
release, which means the package now produces real diagnostics.

1. Remove `custom_lint` from `dev_dependencies` and the `custom_lint:` and
   `analyzer: plugins:` entries that referenced this package.
2. Run `flutter_quality_lints init`.

| 0.9.x | 1.0.0 |
| --- | --- |
| `avoid_empty_catch_blocks` | Removed. Use the official `empty_catches`. |
| `avoid_build_context_across_async` | Removed. Use the official `use_build_context_synchronously`; `avoid_set_state_after_await` covers the `setState` case it misses. |
| `prefer_trailing_commas` | Removed. `dart format` manages trailing commas since Dart 3.7. |
| `avoid_widget_rebuilds` | Replaced by `avoid_widget_helper_methods`, `avoid_inline_future_in_builder` and `avoid_global_key_in_build`. |
| `FlutterQualityLints.*Rules`, `LintRule` | Replaced by `allRules`, `allRuleDocs` and `Preset`. |
| `AutoFixEngine` and the `fix` command | Removed (text based edits were unsafe). Use the IDE quick fixes or your agent. |
| `performance`, `security`, `accessibility`, `optimize`, `report` commands | Replaced by `analyze`, which reports real findings of every category. |

`package:flutter_quality_lints/official_lints.yaml` is an optional include
that turns on the official lints mentioned above.

## Limitations

- The rules look at one class or file at a time. `avoid_undisposed_controllers`
  accepts any `dispose`/`cancel`/`close` call on the field anywhere in the
  class and does not follow controllers stored in collections;
  `avoid_set_state_after_await` does not reason about branches.
- `avoid_hardcoded_secrets` and `avoid_logging_sensitive_data` are heuristics
  based on names and well-known formats. They complement, and do not replace,
  a secret scanner in CI.
- `enforce_layer_dependencies` recognizes layers by folder name
  (configurable), not by what the code does.
- The detection was tuned on about 1,000 files of real Flutter code (the
  Flutter API samples and galleries and several pub packages). Expect some
  false positives on code styles it has not seen; please report them.

## Contributing

```bash
dart pub get
dart test
```

To add a rule: create `lib/src/rules/<name>.dart` with the `AnalysisRule` and
its `RuleDoc`, register it in `lib/src/catalog.dart`, add
`test/rules/<name>_test.dart`, and run `dart run tool/generate_docs.dart`.

## License

MIT. See [LICENSE](LICENSE).
