## 2.0.3

- Allow analyzer 14. A project whose own analyzer plugin depends on analyzer
  14 could not load this plugin beside it, because all plugins of one project
  resolve into one package.

## 2.0.2

- Fix: a closure that is directly a branch of `?:`, three or more functions
  deep, added a nesting level that was never taken off. Every later function
  in the file scored too high, by one level per such closure. Flutter code
  such as `onPanStart: editable ? (d) { … } : null` inside a `builder`
  closure hit this. Scores can only go down: the code inside such a closure
  scores as before.
- Docs: run `dart analyze` on the package root or on explicit files. With a
  directory argument, such as `dart analyze lib`, the analysis server does
  not run the plugin and reports no issues.

## 2.0.1

- Fix: the analysis server could not load the plugin. Its entrypoint is now
  `lib/main.dart`, which is where the analysis server looks for the top-level
  `plugin`.
- Fix: a closure or nested function was reported at the name of the method or
  function around it, so every closure of one function landed on the same
  spot. Each is now reported at its own name, at the variable it is assigned
  to, or at its parameter list.
- Docs: the install instructions now use the top-level `plugins:` section
  with `diagnostics: cognitive_complexity: true`; the `analyzer: plugins:`
  list in the 2.0.0 instructions does not load the plugin. The package no
  longer goes in `dev_dependencies`.
- Docs: severity is set under the plugin's `diagnostics:`, for example
  `cognitive_complexity: warning`. The `analyzer: errors:` block that the
  2.0.0 docs pointed to has no effect on plugin diagnostics.
- Docs: a subdirectory `analysis_options.yaml` can set its own threshold, the
  threshold falls back to 10 without a warning when its value is invalid, and
  a changed threshold needs an analysis server restart.
- The minimum SDK is now Dart 3.11. `analyzer` 13 already needed it, so 2.0.0
  did not resolve on an older SDK either.
- Added an `example/` package, and end-to-end tests that run `dart analyze`
  with the plugin on the example and on a generated package.

## 2.0.0

- **Breaking:** migrated from the deprecated `custom_lint_builder` to
  `analysis_server_plugin`. The plugin is now loaded directly by the Dart
  analysis server instead of through `custom_lint`.
- **Breaking:** users no longer activate the rule under a `custom_lint:` block
  in `analysis_options.yaml`. Activate the plugin via the top-level `plugins:` section and
  configure the threshold under a top-level `cognitive_complexity:` block.
- **Breaking:** removed the per-rule `severity:` option. Use the analyzer's
  standard `analyzer.errors:` mechanism to override severity.
- Bumped minimum SDK to `^3.6.0` (required by `analysis_server_plugin`).

## 1.0.1

- Bump version.

## 1.0.0

- Initial version.
