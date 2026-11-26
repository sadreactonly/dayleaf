import 'dart:io';

import 'package:dayleaf/dayleaf.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2 || !{'prepare', 'render'}.contains(args[0])) {
    stderr.writeln('usage: dayleaf <prepare|render> <manifest.json>');
    exitCode = 64;
    return;
  }
  try {
    await runManifestCommand(args[0], args[1]);
  } catch (error, stack) {
    stderr.writeln('dayleaf failed: $error');
    stderr.writeln(stack);
    exitCode = 1;
  }
}
