import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:intl/intl.dart';

import '../models/article.dart';
import '../models/edition_template.dart';
import 'edition_template_renderers.dart';
import 'image_fetcher.dart';

part 'epub/edition_preparer.dart';
part 'epub/html_sanitizer.dart';
part 'epub/text_cleanup.dart';
part 'epub/documents.dart';
part 'epub/markup.dart';

/// Builds an EPUB from grouped news articles using distinct edition templates.
class EpubBuilder {
  final ImageFetcher _imageFetcher;

  EpubBuilder(this._imageFetcher);

  Future<File> build({
    required String paperName,
    required DateTime date,
    required Map<String, List<Article>> sections,
    required String outputPath,
    EditionTemplate template = EditionTemplate.classicNewspaper,
    Uint8List? mastheadFont,
    int editionNumber = 1,
    String? introduction,
  }) async {
    final title = '$paperName — ${DateFormat('MMM d, y').format(date)}';
    final preparedResult = await _EpubEditionPreparer(_imageFetcher).prepare(
      paperName: paperName,
      title: title,
      date: date,
      editionNumber: editionNumber,
      sections: sections,
      introduction: introduction,
    );
    final prepared = preparedResult.edition;
    final preparedImages = preparedResult.imageAssets;

    final renderer = createTemplateRenderer(template);
    final includeMastheadFont =
        renderer.usesMastheadFont && mastheadFont != null;
    final archive = Archive();

    void addFile(String name, List<int> bytes, {bool compress = true}) {
      final file = ArchiveFile(name, bytes.length, bytes);
      if (!compress) {
        file.compression = CompressionType.none;
      }
      archive.addFile(file);
    }

    void addText(String name, String content, {bool compress = true}) =>
        addFile(name, utf8.encode(content), compress: compress);

    addText('mimetype', 'application/epub+zip', compress: false);
    addText('META-INF/container.xml', _containerXml());
    addText(
      'OEBPS/styles.css',
      renderer.buildStylesCss(hasMastheadFont: includeMastheadFont),
    );
    if (includeMastheadFont) {
      addFile('OEBPS/fonts/masthead.ttf', mastheadFont);
    }

    addText(
      'OEBPS/front.xhtml',
      _xhtml('Front Page', renderer.buildFrontPage(prepared)),
    );
    addText(
      'OEBPS/contents.xhtml',
      _xhtml('What\'s in this issue', renderer.buildContentsPage(prepared)),
    );

    for (
      var sectionIndex = 0;
      sectionIndex < prepared.sections.length;
      sectionIndex++
    ) {
      final section = prepared.sections[sectionIndex];
      addText(
        'OEBPS/sec_$sectionIndex.xhtml',
        _xhtml(section.title, renderer.buildSectionPage(prepared, section)),
      );
      for (final article in section.articles) {
        addText(
          'OEBPS/art_${article.index}.xhtml',
          _xhtml(article.title, renderer.buildArticlePage(prepared, article)),
        );
      }
    }

    for (final entry in preparedImages.entries) {
      addFile('OEBPS/${entry.key}', entry.value);
    }

    final identifier = 'urn:dayleaf:${DateTime.now().microsecondsSinceEpoch}';
    addText(
      'OEBPS/content.opf',
      _contentOpf(
        prepared,
        preparedImages.keys.toList(growable: false),
        hasFont: includeMastheadFont,
        template: template,
        identifier: identifier,
      ),
    );
    addText('OEBPS/toc.ncx', _tocNcx(prepared, identifier));

    final encoded = ZipEncoder().encode(archive);
    final file = File(outputPath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(encoded);
    return file;
  }
}
