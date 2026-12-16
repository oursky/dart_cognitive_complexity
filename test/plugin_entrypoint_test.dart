// The analysis server loads a plugin by generating a program that imports
// `package:<plugin>/main.dart` and reads its top-level `plugin`.
import 'package:analysis_server_plugin/plugin.dart';
import 'package:dart_cognitive_complexity/main.dart' as entrypoint;
import 'package:test/test.dart';

void main() {
  test('lib/main.dart exposes the plugin the analysis server loads', () {
    expect(entrypoint.plugin, isA<Plugin>());
    expect(entrypoint.plugin.name, equals('dart_cognitive_complexity'));
  });
}
