import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:dayleaf/dayleaf.dart';
import 'package:dayleaf/src/services/network_safety.dart';
import 'package:test/test.dart';

void main() {
  test('transport rejects credentials and non-HTTP URLs before DNS', () async {
    var resolutions = 0;
    final transport = SafeHttpTransport(
      resolver: (_) async {
        resolutions++;
        return [InternetAddress('8.8.8.8')];
      },
    );
    for (final url in [
      'https://user:secret@example.com/feed',
      'file:///tmp/feed',
    ]) {
      await expectLater(transport.get(Uri.parse(url)), throwsFormatException);
    }
    expect(resolutions, 0);
  });
  test('CLI rejects unknown protocol versions', () async {
    final dir = await Directory.systemTemp.createTemp('protocol-test');
    try {
      final file = File('${dir.path}/manifest.json');
      await file.writeAsString(jsonEncode({'version': 2, 'jobId': 'job'}));
      await expectLater(
        runManifestCommand('prepare', file.path),
        throwsFormatException,
      );
    } finally {
      await dir.delete(recursive: true);
    }
  });
  test('rejects loopback, private IPv4, and IPv6 destinations', () async {
    expect(await isPublicHttpUrl('http://localhost/feed.xml'), isFalse);
    expect(await isPublicHttpUrl('http://127.0.0.1/feed.xml'), isFalse);
    expect(await isPublicHttpUrl('http://192.168.1.20/feed.xml'), isFalse);
    expect(await isPublicHttpUrl('http://[::1]/feed.xml'), isFalse);
    expect(await isPublicHttpUrl('file:///etc/passwd'), isFalse);
    expect(
      await isPublicHttpUrl(
        'http://mapped.test/feed.xml',
        resolver: (_) async => [InternetAddress('::ffff:127.0.0.1')],
      ),
      isFalse,
    );
    expect(
      await isPublicHttpUrl(
        'http://unspecified.test/feed.xml',
        resolver: (_) async => [InternetAddress('0.0.0.0')],
      ),
      isFalse,
    );
    expect(
      await isPublicHttpUrl(
        'http://multicast.test/feed.xml',
        resolver: (_) async => [InternetAddress('224.0.0.1')],
      ),
      isFalse,
    );
    expect(
      await isPublicHttpUrl(
        'http://reserved.test/feed.xml',
        resolver: (_) async => [InternetAddress('192.0.2.1')],
      ),
      isFalse,
    );
  });

  test(
    'prepare and render preserve the selected template and article body',
    () async {
      final engine = EditionEngine();
      final manifest = EditionManifest(
        jobId: 'job-1',
        date: DateTime(2026, 10, 13),
        template: EditionTemplate.briefing,
        paperName: 'The Daily',
        editionNumber: 7,
        sections: {
          'World': [
            Article(
              title: 'A long headline',
              sourceTitle: 'Example',
              section: 'World',
              contentHtml: '<p>Full article content remains available.</p>',
              aiEdited: true,
            ),
          ],
        },
      );
      final prepared = await engine.prepare(manifest);
      expect(prepared['template'], 'briefing');
      expect(prepared['failedFeeds'], isEmpty);

      final dir = await Directory.systemTemp.createTemp('edition_engine_test');
      addTearDown(() => dir.delete(recursive: true));
      final output = '${dir.path}/edition.epub';
      final result = await engine.render(
        EditionManifest(
          jobId: manifest.jobId,
          date: manifest.date,
          template: manifest.template,
          paperName: manifest.paperName,
          editionNumber: manifest.editionNumber,
          sections: _sectionsFromPrepared(prepared['sections'] as Map),
          outputPath: output,
          introduction: 'A short introduction based on today\'s reporting.',
        ),
      );
      expect(result['template'], 'briefing');
      final archive = ZipDecoder().decodeBytes(
        await File(output).readAsBytes(),
      );
      final opf = utf8.decode(
        archive.files
                .firstWhere((file) => file.name == 'OEBPS/content.opf')
                .content
            as List<int>,
      );
      expect(opf, contains('daily:template'));
      expect(
        utf8.decode(
          archive.files
                  .firstWhere((file) => file.name == 'OEBPS/art_0.xhtml')
                  .content
              as List<int>,
        ),
        contains('Full article content remains available'),
      );
      final front = utf8.decode(
        archive.files
                .firstWhere((file) => file.name == 'OEBPS/front.xhtml')
                .content
            as List<int>,
      );
      expect(front, contains('Editor&apos;s introduction'));
      final article = utf8.decode(
        archive.files
                .firstWhere((file) => file.name == 'OEBPS/art_0.xhtml')
                .content
            as List<int>,
      );
      expect(article, contains('AI-assisted edit'));

      for (final template in EditionTemplate.values) {
        final templateOutput = '${dir.path}/${template.name}.epub';
        await engine.render(
          EditionManifest(
            jobId: 'job-${template.name}',
            date: manifest.date,
            template: template,
            paperName: manifest.paperName,
            editionNumber: manifest.editionNumber,
            sections: manifest.sections,
            outputPath: templateOutput,
          ),
        );
        expect(File(templateOutput).existsSync(), isTrue);
      }
    },
  );

  test('prepare applies bounded source-aware curation settings', () async {
    final now = DateTime(2026, 10, 13, 12);
    Article article(String title, String source, String section) => Article(
      title: title,
      sourceTitle: source,
      section: section,
      publishedAt: now,
      contentHtml: '<p>one two three four</p>',
    );
    final result = await EditionEngine().prepare(
      EditionManifest(
        jobId: 'curated',
        date: now,
        template: EditionTemplate.classicNewspaper,
        paperName: 'Sports',
        editionNumber: 1,
        sections: {
          'Sport': [
            article('Same headline', 'A', 'Sport'),
            article('Same headline', 'B', 'Sport'),
            article('Different headline', 'B', 'Sport'),
          ],
        },
        curation: const EditionCuration(
          maxArticles: 2,
          maxPerSource: 1,
          deduplicate: true,
        ),
      ),
    );
    final articles = result['articles'] as List;
    expect(articles, hasLength(2));
    expect((articles[0] as Map)['title'], 'Same headline');
    expect((articles[1] as Map)['title'], 'Different headline');
  });

  test('Go v1 flat articles manifest renders without refetching', () async {
    final dir = await Directory.systemTemp.createTemp(
      'edition_engine_go_contract',
    );
    addTearDown(() => dir.delete(recursive: true));
    final output = '${dir.path}/edition.epub';
    final manifest = EditionManifest(
      jobId: 'go-job',
      date: DateTime(2026, 10, 13),
      template: EditionTemplate.classicNewspaper,
      paperName: 'The Daily',
      editionNumber: 1,
      // An explicitly empty source list must not trigger a fetch.
      sources: const [],
      articles: const [
        Article(
          title: 'Worker article',
          sourceTitle: 'Fixture',
          section: 'World',
          contentHtml: '<p>Worker full text</p>',
        ),
      ],
      outputPath: output,
    );
    final result = await EditionEngine().render(manifest);
    expect(result['articleCount'], 1);
    expect(File(output).existsSync(), isTrue);
  });
}

Map<String, List<Article>> _sectionsFromPrepared(Map raw) => raw.map(
  (key, value) => MapEntry(
    key.toString(),
    (value as List)
        .map(
          (article) => Article(
            title: article['title'] as String,
            sourceTitle: article['sourceTitle'] as String,
            section: article['section'] as String,
            contentHtml: article['contentHtml'] as String,
            link: article['link'] as String?,
            author: article['author'] as String?,
            publishedAt: DateTime.tryParse(
              article['publishedAt'] as String? ?? '',
            ),
            leadImageUrl: article['leadImageUrl'] as String?,
            aiEdited: article['aiEdited'] as bool? ?? false,
          ),
        )
        .toList(),
  ),
);
