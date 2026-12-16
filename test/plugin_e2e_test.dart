// End-to-end tests: run `dart analyze` on real packages, so the analysis
// server loads and builds this plugin. They catch what the unit tests cannot,
// such as a plugin the server fails to load, or options the server ignores.
//
// Each `dart analyze` run takes several seconds, so `dart_test.yaml` skips
// these by default. Run them with:
//
//     dart test --run-skipped -t e2e
@Tags(['e2e'])
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  final pluginDir = p.normalize(p.absolute('.'));

  group('example package', () {
    late List<Diagnostic> diagnostics;

    setUpAll(() async {
      diagnostics = await analyze(p.join(pluginDir, 'example'));
    });

    test('reports only the function over the threshold, at error severity', () {
      expect(diagnostics, [
        const Diagnostic(
          severity: 'ERROR',
          path: 'lib/orders.dart',
          line: 3,
          message:
              'Refactor this function to reduce its Cognitive Complexity '
              'from 8 to 5',
        ),
      ]);
    });
  });

  group('configured package', () {
    late List<Diagnostic> diagnostics;

    setUpAll(() async {
      // The real path: on macOS the temp folder is behind a symlink, and the
      // analyzer reports real paths.
      final dir = Directory(
        (await Directory.systemTemp.createTemp(
          'cc_e2e_',
        )).resolveSymbolicLinksSync(),
      );
      addTearDown(() => dir.delete(recursive: true));
      writePackage(dir.path, {
        'pubspec.yaml': '''
name: cc_e2e
publish_to: none
environment:
  sdk: ^3.11.0
''',
        'analysis_options.yaml':
            '''
plugins:
  dart_cognitive_complexity:
    path: $pluginDir
    diagnostics:
      cognitive_complexity: warning
cognitive_complexity:
  threshold: 3
''',
        'lib/over.dart': nestedIfs(3), // scores 6
        'lib/at_threshold.dart': '''
int atThreshold(int a) {
  if (a > 0) return 1;
  if (a > 1) return 2;
  if (a > 2) return 3;
  return 0;
}
''',
        'lib/ignored.dart':
            '// ignore: dart_cognitive_complexity/cognitive_complexity\n'
            '${nestedIfs(3)}',
        'test/analysis_options.yaml': '''
include: ../analysis_options.yaml
cognitive_complexity:
  threshold: 10
''',
        'test/under_test.dart': nestedIfs(3), // scores 6
        'test/over_test.dart': nestedIfs(5), // scores 15
      });
      diagnostics = await analyze(dir.path);
    });

    test('uses the threshold and severity from analysis_options.yaml', () {
      expect(
        diagnostics,
        contains(
          const Diagnostic(
            severity: 'WARNING',
            path: 'lib/over.dart',
            line: 1,
            message:
                'Refactor this function to reduce its Cognitive Complexity '
                'from 6 to 3',
          ),
        ),
      );
    });

    test('does not report a score equal to the threshold', () {
      expect(
        diagnostics.map((d) => d.path),
        isNot(contains('lib/at_threshold.dart')),
      );
    });

    test('honours an ignore comment', () {
      expect(
        diagnostics.map((d) => d.path),
        isNot(contains('lib/ignored.dart')),
      );
    });

    test('uses the threshold from a subdirectory analysis_options.yaml', () {
      expect(
        diagnostics.map((d) => d.path),
        isNot(contains('test/under_test.dart')),
      );
      expect(
        diagnostics,
        contains(
          const Diagnostic(
            severity: 'WARNING',
            path: 'test/over_test.dart',
            line: 1,
            message:
                'Refactor this function to reduce its Cognitive Complexity '
                'from 15 to 10',
          ),
        ),
      );
    });

    test('reports nothing else', () {
      expect(diagnostics, hasLength(2));
    });
  });
}

/// A function with [depth] nested `if`s. It scores 1 + 2 + ... + [depth].
String nestedIfs(int depth) {
  final buffer = StringBuffer('int nested(int a) {\n');
  for (var i = 0; i < depth; i++) {
    buffer.writeln('${'  ' * (i + 1)}if (a > $i) {');
  }
  buffer.writeln('${'  ' * (depth + 1)}return 1;');
  for (var i = depth; i > 0; i--) {
    buffer.writeln('${'  ' * i}}');
  }
  buffer.writeln('  return 0;\n}');
  return buffer.toString();
}

void writePackage(String root, Map<String, String> files) {
  files.forEach((path, content) {
    File(p.join(root, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  });
}

/// Runs `dart pub get` and `dart analyze` in [packageDir] with the Dart SDK
/// that runs this test, and returns the cognitive_complexity diagnostics.
Future<List<Diagnostic>> analyze(String packageDir) async {
  final dart = Platform.resolvedExecutable;
  final pubGet = await Process.run(dart, [
    'pub',
    'get',
  ], workingDirectory: packageDir);
  expect(pubGet.exitCode, 0, reason: '${pubGet.stdout}${pubGet.stderr}');

  final result = await Process.run(dart, [
    'analyze',
    '--format=machine',
  ], workingDirectory: packageDir);
  return '${result.stdout}'
      .split('\n')
      .map((line) => line.split('|'))
      .where(
        (fields) => fields.length >= 8 && fields[2] == 'COGNITIVE_COMPLEXITY',
      )
      .map(
        (fields) => Diagnostic(
          severity: fields[0],
          path: p.relative(fields[3], from: packageDir),
          line: int.parse(fields[4]),
          message: fields.sublist(7).join('|'),
        ),
      )
      .toList();
}

/// One line of `dart analyze --format=machine` output.
class Diagnostic {
  const Diagnostic({
    required this.severity,
    required this.path,
    required this.line,
    required this.message,
  });

  final String severity;

  /// Relative to the analysed package.
  final String path;
  final int line;
  final String message;

  @override
  bool operator ==(Object other) =>
      other is Diagnostic &&
      other.severity == severity &&
      other.path == path &&
      other.line == line &&
      other.message == message;

  @override
  int get hashCode => Object.hash(severity, path, line, message);

  @override
  String toString() => '$severity $path:$line $message';
}
