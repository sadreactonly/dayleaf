part of '../../dayleaf.dart';

/// Reads a bounded version-1 manifest and writes one JSON result to stdout.
///
/// Throws on invalid input or rendering failure. The executable translates
/// those failures into exit code 1 and stderr diagnostics; library callers
/// should use [EditionEngine] directly if they need a returned value.
Future<void> runManifestCommand(String command, String path) async {
  final file = File(path);
  if (await file.length() > 32 * 1024 * 1024) {
    throw const FormatException('Manifest exceeds size limit');
  }
  final input = jsonDecode(await file.readAsString());
  if (input is! Map) {
    throw const FormatException('Manifest must be a JSON object');
  }
  if (input['version'] != 1 ||
      input['jobId'] is! String ||
      (input['jobId'] as String).isEmpty) {
    throw const FormatException('Expected version 1 and a job ID');
  }
  final manifest = EditionManifest.fromJson(Map<String, dynamic>.from(input));
  final engine = EditionEngine();
  final result = command == 'prepare'
      ? await engine.prepare(manifest)
      : command == 'render'
      ? await engine.render(manifest)
      : (throw ArgumentError.value(
          command,
          'command',
          'Expected prepare or render',
        ));
  stdout.writeln(jsonEncode(result));
}
