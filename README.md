# dart_cognitive_complexity

A cognitive complexity linter for Dart libraries or applications.

This plugin runs inside the Dart analysis server via
[`analysis_server_plugin`](https://pub.dev/packages/analysis_server_plugin),
with the complexity metric ported from
[eslint-plugin-sonarjs](https://github.com/SonarSource/eslint-plugin-sonarjs/blob/b8bf961931513d46a88a0d3bb48f79c04ecf4bd7/src/rules/cognitive-complexity.ts).

## Install

Add the plugin to the top-level `plugins:` section of your
`analysis_options.yaml`, and enable its `cognitive_complexity` rule:

```yaml
plugins:
  dart_cognitive_complexity:
    version: ^2.0.2
    diagnostics:
      cognitive_complexity: true
```

The analysis server downloads and builds the plugin itself, so it does not go
in your `pubspec.yaml`. Lint rules from analyzer plugins are off until enabled,
which is what the `diagnostics:` entry does.

Requires Dart 3.11 or later. Dart 3.10 introduced the analyzer plugin system,
but the `analyzer` version this plugin is built on needs Dart 3.11. The old
`analyzer: plugins:` list does not load this plugin.

## Config

Configure the threshold under a top-level `cognitive_complexity:` block in
the same `analysis_options.yaml`:

```yaml
cognitive_complexity:
  threshold: 15 # default 10
```

If the threshold is not a whole number (a quoted `"15"` counts as text), or
the options file is not valid YAML, the plugin uses the default of 10 and
does not warn you.

The plugin reads this block from the `analysis_options.yaml` nearest to each
analysed file; it does not follow `include:`. It reads the value once, so
restart the analysis server after you change it.

### A different threshold for some directories

An `analysis_options.yaml` in a subdirectory, such as `test/`, can set its
own threshold. It must include the root file, or the rule does not run there
at all, and it must repeat the whole `cognitive_complexity:` block, or the
threshold there is the default of 10, not the root's value:

```yaml
# test/analysis_options.yaml
include: ../analysis_options.yaml

cognitive_complexity:
  threshold: 30
```

A subdirectory file cannot change the `plugins:` section.

### Severity

The rule reports at `error` severity. To change it, give a severity in place
of `true` under the plugin's `diagnostics:`:

```yaml
plugins:
  dart_cognitive_complexity:
    version: ^2.0.2
    diagnostics:
      cognitive_complexity: warning # info | warning | error
```

The analyzer's `analyzer: errors:` block does not apply to plugin
diagnostics: it reports `cognitive_complexity` as an unrecognized code.

To silence one report, use
`// ignore: dart_cognitive_complexity/cognitive_complexity`.

## Running

Run `dart analyze`; the diagnostics also show up in your IDE. No separate
runner is needed.

In a Flutter project, use `dart analyze` rather than `flutter analyze` in CI:
`flutter analyze` (Flutter 3.47) can finish before the plugin's diagnostics
arrive and report no issues.

Run it on the package root (`dart analyze` with no path, or `dart analyze .`),
or on explicit files. Given a subdirectory, such as `dart analyze lib`, the
analysis server (Dart 3.13) applies the `linter:` rules but does not run the
plugin, and prints "No issues found!". A directory anywhere in the argument
list has the same effect, even on files that are also named explicitly.

## Migrating from 1.x

Version 2.0 dropped `custom_lint_builder`. To migrate:

- Remove `custom_lint` and `dart_cognitive_complexity` from your dev
  dependencies, and remove `custom_lint` from `analyzer.plugins:`.
- Add `dart_cognitive_complexity` to the top-level `plugins:` section as
  shown in [Install](#install).
- Move the rule options from the `custom_lint:` block to a top-level
  `cognitive_complexity:` block.
- Replace any `severity:` setting with a severity under the plugin's
  `diagnostics:`, as shown in [Severity](#severity).

## Development

The repository has a Makefile; `make help` lists its targets.

| Command | What it runs |
| --- | --- |
| `make deps` | `dart pub get` |
| `make test` | The unit tests. |
| `make e2e` | The end-to-end tests (about 15 seconds). |
| `make lint` | `dart analyze`, and a check that `dart format` would change nothing. |
| `make format` | `dart format` on every Dart file. |
| `make check` | `lint`, `test` and `e2e`. Run it before a release. |
| `make publish-dry-run` | `dart pub publish --dry-run` |

The end-to-end tests in `test/plugin_e2e_test.dart` run `dart analyze` with
this plugin on [`example/`](example/) and on a generated package, so they
catch problems the unit tests cannot, such as an analysis server that fails to
load the plugin. Plain `dart test` skips them; `make e2e` runs
`dart test --run-skipped -t e2e`.

To use another Dart SDK, pass its `dart`: `make check DART=/path/to/dart`.
