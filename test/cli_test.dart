import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  final root = Directory.current.path;
  late Directory temporary;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('dayleaf_cli_');
  });
  tearDown(() => temporary.delete(recursive: true));

  Future<ProcessResult> runCli(List<String> arguments) =>
      Process.run(Platform.resolvedExecutable, [
        '--packages=$root/.dart_tool/package_config.json',
        '$root/bin/dayleaf.dart',
        ...arguments,
      ], workingDirectory: temporary.path);

  Future<File> writeManifest(Map<String, dynamic> manifest) async =>
      File('${temporary.path}/manifest.json')
        ..writeAsStringSync(jsonEncode(manifest));

  test('invalid command returns usage on stderr with exit code 64', () async {
    final result = await runCli(['unknown']);
    expect(result.exitCode, 64);
    expect(result.stdout, isEmpty);
    expect(result.stderr, contains('usage: dayleaf'));
  });

  test('invalid protocol fails without a success payload', () async {
    final manifest = await writeManifest({'version': 2, 'jobId': 'bad'});
    final result = await runCli(['render', manifest.path]);
    expect(result.exitCode, 1);
    expect(result.stdout, isEmpty);
    expect(result.stderr, contains('Expected version 1 and a job ID'));
  });

  test('offline example renders outside the repository directory', () async {
    final result = await runCli(['render', '$root/example/articles.json']);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final output = jsonDecode(result.stdout as String) as Map;
    expect(output['articleCount'], 2);
    expect(output['outputPath'], 'example.epub');
    expect(File('${temporary.path}/example.epub').existsSync(), isTrue);
    expect(result.stderr, isEmpty);
  });

  test('prepare output can be inspected and passed to render', () async {
    final prepared = await runCli(['prepare', '$root/example/articles.json']);
    expect(prepared.exitCode, 0, reason: '${prepared.stderr}');
    final payload =
        jsonDecode(prepared.stdout as String) as Map<String, dynamic>;
    expect(payload['failedFeeds'], isEmpty);
    expect(payload['articles'], hasLength(2));
    expect(payload.containsKey('outputPath'), isFalse);
    final manifest = await writeManifest({
      ...payload,
      'outputPath': 'prepared.epub',
    });
    final rendered = await runCli(['render', manifest.path]);
    expect(rendered.exitCode, 0, reason: '${rendered.stderr}');
    expect(File('${temporary.path}/prepared.epub').existsSync(), isTrue);
  });

  test('render requires an output path', () async {
    final manifest = await writeManifest({
      'version': 1,
      'jobId': 'missing-output',
      'articles': <Object>[],
    });
    final result = await runCli(['render', manifest.path]);
    expect(result.exitCode, 1);
    expect(result.stdout, isEmpty);
    expect(result.stderr, contains('render requires outputPath'));
  });
}
