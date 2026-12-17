# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-17

A rewrite on top of the official Dart analyzer plugin system. See "Migrating
from 0.9.x" in the README.

### Changed (breaking)

- The package is now an analyzer plugin built with `analysis_server_plugin`
  instead of `custom_lint`. It is enabled in the top-level `plugins:` section
  of `analysis_options.yaml` and requires Dart 3.11 (Flutter 3.41) or later.
- The package no longer depends on the Flutter SDK.
- The public Dart API is now the rule catalog (`allRules`, `allRuleDocs`,
  `ruleDocFor`, `Preset`, `RuleDoc`). `FlutterQualityLints` and `LintRule`
  were removed.
- The CLI commands are now `init`, `analyze`, `rules`, `explain` and `agent`.

### Fixed

- Rules now report diagnostics. In 0.9.x the base visitor never visited any
  node and the plugin entry point was missing, so no rule ever fired.
- The CLI now analyzes the project. In 0.9.x every command printed hardcoded
  sample results, through `dart:developer` logging that is not shown in a
  terminal.

### Added

- New rules: `avoid_set_state_after_await`, `avoid_undisposed_controllers`,
  `avoid_async_lifecycle_methods`, `avoid_inline_future_in_builder`,
  `avoid_global_key_in_build`, `prefer_media_query_aspect_methods`,
  `avoid_widget_helper_methods`, `avoid_shrink_wrap_in_lists`,
  `avoid_logging_sensitive_data`, `avoid_insecure_http`,
  `avoid_flutter_imports_in_domain`, `require_icon_button_tooltip` and
  `require_image_semantic_label`.
- IDE quick fixes for `avoid_set_state_after_await`,
  `avoid_undisposed_controllers`, `avoid_async_lifecycle_methods`,
  `avoid_insecure_http` and `prefer_media_query_aspect_methods`.
- Configurable thresholds and layer folder names, in a `flutter_quality_lints`
  section of `analysis_options.yaml`.
- `analyze --update-baseline`: records the current findings so that only new
  ones are reported, to adopt the plugin in an existing codebase.
- `analyze --changed [--base <ref>]`: analyzes only the Dart files that changed
  in git.
- `example/`: a small shop app that triggers every rule, with its own tests
  and a guide to try each feature.
- `analyze --format json`: findings together with the rationale and fix recipe
  of each violated rule, for AI agents and scripts. Also `--format markdown`,
  `--fail-on`, `--rule` and `--all`.
- `init`: enables the plugin in `analysis_options.yaml` with a `minimal`,
  `recommended` or `strict` preset, preserving the rest of the file.
- `agent`: generates an Agent Skill (`SKILL.md` and rule reference) and/or an
  `AGENTS.md` section so coding agents find and fix findings correctly.
- `explain <rule>` and `doc/rules.md`: rationale, bad/good example and fix
  instructions for every rule.
- `package:flutter_quality_lints/official_lints.yaml`: optional include with
  the official lints that replace removed rules.
- A test suite that runs every rule and quick fix against real resolved code,
  and CI on the oldest supported (3.11) and the current Dart SDK.

### Rewritten

- `avoid_hardcoded_secrets`, `enforce_layer_dependencies`,
  `prefer_stateless_widgets`, `prefer_slivers_over_columns`,
  `prefer_single_widget_per_file`, `avoid_long_methods`,
  `avoid_magic_numbers`, `avoid_nested_conditionals` and `prefer_early_return`
  keep their names with more precise detection that resolves types instead of
  matching class names. `avoid_magic_numbers` now only reports numbers used in
  comparisons and arithmetic, not layout values passed to widgets.

### Removed

- `avoid_empty_catch_blocks`, `avoid_build_context_across_async` and
  `prefer_trailing_commas`: covered by the official `empty_catches` and
  `use_build_context_synchronously` lints and by `dart format`.
- `avoid_widget_rebuilds`: replaced by `avoid_widget_helper_methods`,
  `avoid_inline_future_in_builder` and `avoid_global_key_in_build`.
- `AutoFixEngine` and the `fix`, `performance`, `optimize`, `security`,
  `accessibility` and `report` commands.

## [0.9.1] - 2025-01-28

### Added
- **Auto-Fix Engine**: Automatic code correction engine with 6 intelligent fix types
- **CLI `fix` command**: New command for applying automatic code corrections
  - Dry-run mode to preview changes without applying them
  - Processing of individual files or complete directories
  - Automatic filtering of generated files
- **Programmatic API** for Auto-Fix Engine integration in custom tools
- **Complete example** of Auto-Fix Engine usage in `example/auto_fix_example.dart`

### Available Auto-Fixes
1. **AddConstToWidgetFix**: Adds `const` to widget constructors when possible
2. **AddTrailingCommaFix**: Adds trailing commas for better code formatting
3. **ConvertToStatelessWidgetFix**: Converts StatefulWidget to StatelessWidget when appropriate
4. **AddMountedCheckFix**: Adds `mounted` checks after async operations
5. **SimplifyConditionalFix**: Simplifies nested conditionals (prepared for expansion)
6. **RemoveMagicNumberFix**: Extracts magic numbers to constants (prepared for expansion)

### Improved
- **Updated documentation** with Auto-Fix Engine usage examples
- **Enhanced CLI** with new command and advanced options
- **Fixed example** with explicit types and better logging practices

### Technical
- Syntactic analysis before applying corrections
- Safe processing with file validation
- Detailed metrics of fixes applied per file
- Complete integration with existing linting system

## [0.9.0] - 2025-01-28

### Added

#### New Rule Categories
- Flutter Performance Rules (4 new rules):
  - prefer_slivers_over_columns - Optimizes scrolling performance for long lists
  - avoid_widget_rebuilds - Detects unnecessary widget rebuilds  
  - prefer_stateless_widgets - Suggests StatelessWidget when appropriate
  - avoid_build_context_across_async - Prevents common async context errors

- Architecture Rules (1 new rule):
  - enforce_layer_dependencies - Validates clean architecture layer dependencies

- Security Rules (1 new rule):
  - avoid_hardcoded_secrets - Detects API keys, passwords, and other secrets

#### Advanced CLI Tool
- Comprehensive analysis engine with quality scoring (0-10.0 scale)
- Performance profiling: widget tree analysis, memory leak detection, rebuild detection
- Security scanning: secret detection, vulnerability assessment, input validation checking
- Accessibility compliance: WCAG 2.1 AA validation, semantic labels, color contrast
- Report generation: HTML, JSON, and Markdown formats with interactive features
- Auto-Fix Engine: Automatic code correction with 6 intelligent fixes

#### Enhanced Configuration
- Rule presets: basicRules, recommendedRules, strictRules, performanceRules, securityRules
- Native analysis_options.yaml integration
- Advanced rule configuration with customizable parameters
- Support for rule-specific settings and exclusions

#### CLI Commands
- analyze - Comprehensive code quality analysis
- performance - Performance bottleneck detection and widget optimization
- optimize - Code optimization suggestions with auto-fix capabilities
- security - Security vulnerability scanning and secret detection
- accessibility - WCAG compliance checking and usability validation
- report - Interactive report generation in multiple formats
- fix - Automatic code fixing with dry-run mode and selective application

### Changed
- Reorganized rule structure into logical categories (Core, Performance, Architecture, Security)
- Improved rule execution performance and memory usage
- Enhanced error messages with actionable suggestions
- Updated documentation with comprehensive examples and integration guides

### Improved
- Quality scoring algorithm with detailed metrics
- Analysis accuracy with reduced false positives
- Better handling of complex Flutter/Dart patterns
- Cross-platform compatibility

### Configuration
- Configurable method length limits (default: 50 lines)
- Customizable magic number allowlists
- Adjustable conditional nesting depth limits
- Widget count thresholds for performance rules
- Layer dependency mapping for architecture validation
- Secret detection patterns and safe value filtering

### Statistics
- Total rules: 13 comprehensive linting rules
- Rule categories: 4 distinct categories (Core, Performance, Architecture, Security)
- CLI commands: 6 specialized analysis commands
- Configuration options: 20+ customizable parameters
- Test coverage: Complete unit test suite
- Documentation: Comprehensive with examples and integration guides

## [0.0.1] - 2025-01-15

### Added
- Initial release of Flutter Quality Lints package
- Core linting rules (7 rules):
  - avoid_empty_catch_blocks - Prevents silent error handling
  - avoid_long_methods - Enforces method length limits
  - avoid_magic_numbers - Requires constants for hardcoded numbers
  - avoid_nested_conditionals - Limits conditional nesting depth
  - prefer_early_return - Encourages guard clauses and early returns
  - prefer_single_widget_per_file - Promotes better code organization
  - prefer_trailing_commas - Ensures consistent code formatting

### Features
- Custom lint integration with Flutter/Dart analyzer
- Flexible rule configuration system
- Rule categorization and preset configurations
- Comprehensive error messages with improvement suggestions
- Easy installation and setup process
- Complete documentation with usage examples

### Technical Implementation
- Base LintRule class for consistent rule implementation
- AST (Abstract Syntax Tree) analysis for accurate code inspection
- Integration with custom_lint package for seamless IDE support
- Comprehensive test suite with 100% coverage
- Modular architecture for easy rule addition and maintenance
