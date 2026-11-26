import 'dart:convert';
import 'dart:io';

import 'package:dayleaf/dayleaf.dart';

/// Run from the repository root: dart run example/library.dart
Future<void> main() async {
  final engine = EditionEngine();
  final prepared = await engine.prepare(
    EditionManifest(
      jobId: 'library-example',
      date: DateTime.utc(2026, 11, 26),
      template: EditionTemplate.minimalDigest,
      paperName: 'My Reading List',
      editionNumber: 1,
      articles: const [
        Article(
          title: 'An edition of your own',
          sourceTitle: 'Dayleaf examples',
          section: 'Ideas',
          contentHtml:
              '<p>Supply articles directly from your application. '
              'Dayleaf handles the EPUB structure and layout.</p>',
        ),
      ],
      curation: const EditionCuration(maxArticles: 5, deduplicate: true),
    ),
  );

  // prepare returns article JSON; add rendering options to that payload.
  final result = await engine.render(
    EditionManifest.fromJson({
      ...prepared,
      'outputPath': 'library-example.epub',
    }),
  );
  stdout.writeln(jsonEncode(result));
}
