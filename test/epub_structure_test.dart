import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:dayleaf/dayleaf.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

void main() {
  for (final template in EditionTemplate.values) {
    test('${template.name} creates a linked, sanitised EPUB', () async {
      final directory = await Directory.systemTemp.createTemp('dayleaf_epub_');
      addTearDown(() => directory.delete(recursive: true));
      final path = '${directory.path}/sample.epub';
      await EditionEngine().render(
        EditionManifest(
          jobId: 'structure-test',
          date: DateTime.utc(2026, 11, 26),
          paperName: 'Science & Ideas',
          editionNumber: 1,
          template: template,
          outputPath: path,
          articles: const [
            Article(
              title: 'A <clear> headline',
              sourceTitle: 'Original examples',
              section: 'Ideas & Making',
              contentHtml:
                  '<p onclick="bad()">Readable &amp; useful.</p>'
                  '<script>bad()</script><iframe src="file:///private"></iframe>'
                  '<a href="javascript:bad()">Unsafe destination</a>'
                  '<p><a href="https://example.com/story">Source</a></p>',
            ),
          ],
        ),
      );

      final bytes = await File(path).readAsBytes();
      // EPUB readers require an uncompressed mimetype as the first ZIP entry.
      expect(bytes[8] | (bytes[9] << 8), 0);
      final archive = ZipDecoder().decodeBytes(bytes);
      final entries = {for (final file in archive.files) file.name: file};
      String text(String name) => utf8.decode(entries[name]!.content);
      expect(archive.files.first.name, 'mimetype');
      expect(text('mimetype'), 'application/epub+zip');
      expect(entries, contains('META-INF/container.xml'));

      for (final entry in entries.keys.where(
        (name) =>
            name.endsWith('.xhtml') ||
            name.endsWith('.opf') ||
            name.endsWith('.ncx') ||
            name.endsWith('.xml'),
      )) {
        expect(
          () => XmlDocument.parse(text(entry)),
          returnsNormally,
          reason: '$entry must be well-formed XML',
        );
      }

      final opf = XmlDocument.parse(text('OEBPS/content.opf'));
      final ncx = XmlDocument.parse(text('OEBPS/toc.ncx'));
      final identifier = opf.descendantElements
          .firstWhere((element) => element.name.local == 'identifier')
          .innerText;
      expect(
        ncx
            .findAllElements('meta')
            .firstWhere((element) => element.getAttribute('name') == 'dtb:uid')
            .getAttribute('content'),
        identifier,
      );
      final items = opf.findAllElements('item').toList();
      final ids = items.map((item) => item.getAttribute('id')).toSet();
      for (final item in items) {
        expect(entries, contains('OEBPS/${item.getAttribute('href')}'));
      }
      for (final reference in opf.findAllElements('itemref')) {
        expect(ids, contains(reference.getAttribute('idref')));
      }
      for (final content in ncx.findAllElements('content')) {
        expect(entries, contains('OEBPS/${content.getAttribute('src')}'));
      }
      final article = text('OEBPS/art_0.xhtml');
      expect(article, contains('Readable &amp; useful.'));
      expect(article, isNot(contains('<script')));
      expect(article, isNot(contains('<iframe')));
      expect(article, isNot(contains('onclick=')));
      expect(article, isNot(contains('javascript:')));
      expect(article, contains('href="https://example.com/story"'));
    });
  }
}
