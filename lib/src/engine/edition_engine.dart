part of '../../dayleaf.dart';

/// Prepares articles and builds EPUBs without Flutter or a hosted service.
///
/// Inject the three collaborators to test the pipeline without networking or
/// to replace feed loading, extraction, or image processing in an application.
class EditionEngine {
  final RssClient rssClient;
  final ArticleExtractor articleExtractor;
  final ImageFetcher imageFetcher;

  EditionEngine({
    RssClient? rssClient,
    ArticleExtractor? articleExtractor,
    ImageFetcher? imageFetcher,
  }) : rssClient = rssClient ?? RssClient(),
       articleExtractor = articleExtractor ?? ArticleExtractor(),
       imageFetcher = imageFetcher ?? ImageFetcher();

  /// Fetches sources when needed, selects articles, and returns serialisable
  /// article data. Failed feeds are reported in `failedFeeds`; other sources
  /// continue. Render-only paths and the introduction are not copied into the
  /// result, so a two-step caller must add them before rendering.
  Future<Map<String, dynamic>> prepare(EditionManifest manifest) async {
    final failedFeeds = <String>[];
    final sections = <String, List<Article>>{};
    if (manifest.articles != null) {
      _addArticles(sections, manifest.articles!);
    } else if (manifest.sections != null) {
      sections.addAll(manifest.sections!);
    } else {
      for (final source in manifest.sources) {
        try {
          final feed = await rssClient.fetchFeed(
            source.url,
            sourceTitle: source.title,
            section: source.section,
          );
          final enriched = <Article>[];
          for (final article in feed.articles) {
            if (article.link == null) {
              enriched.add(article);
              continue;
            }
            final fullText = await articleExtractor.extract(article.link!);
            enriched.add(
              fullText != null &&
                      _textLength(fullText) > _textLength(article.contentHtml)
                  ? article.withContent(fullText)
                  : article,
            );
          }
          sections.putIfAbsent(source.section, () => []).addAll(enriched);
        } catch (error) {
          stderr.writeln('feed ${source.id} failed: $error');
          failedFeeds.add(source.id.isEmpty ? source.title : source.id);
        }
      }
      for (final articles in sections.values) {
        articles.sort(
          (a, b) => (b.publishedAt ?? DateTime(2000)).compareTo(
            a.publishedAt ?? DateTime(2000),
          ),
        );
      }
    }
    _applyCuration(sections, manifest.curation, manifest.date);
    return {
      'version': 1,
      'jobId': manifest.jobId,
      'date': manifest.date.toIso8601String(),
      'template': manifest.template.name,
      'paperName': manifest.paperName,
      'editionNumber': manifest.editionNumber,
      'curation': {
        if (manifest.curation.maxArticles > 0)
          'maxArticles': manifest.curation.maxArticles,
        if (manifest.curation.maxWords > 0)
          'maxWords': manifest.curation.maxWords,
        if (manifest.curation.maxAgeHours > 0)
          'maxAgeHours': manifest.curation.maxAgeHours,
        if (manifest.curation.maxPerSource > 0)
          'maxPerSource': manifest.curation.maxPerSource,
        if (manifest.curation.deduplicate) 'deduplicate': true,
      },
      'failedFeeds': failedFeeds,
      'articles': sections.values
          .expand((articles) => articles)
          .map(_articleJson)
          .toList(growable: false),
      // Keep the grouped alias for callers that organize articles by section.
      'sections': sections.map(
        (key, value) => MapEntry(key, value.map(_articleJson).toList()),
      ),
    };
  }

  int _textLength(String html) => html
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .length;

  void _addArticles(
    Map<String, List<Article>> sections,
    List<Article> articles,
  ) {
    for (final article in articles) {
      sections.putIfAbsent(article.section, () => <Article>[]).add(article);
    }
  }

  /// Writes one EPUB and returns its path, template, and article count.
  ///
  /// Sources are prepared automatically only when neither articles nor
  /// sections are supplied. Supplied HTML images can still trigger downloads;
  /// use text-only content for fully offline rendering. Failures from implicit
  /// preparation are logged, but are not included in this method's result.
  Future<Map<String, dynamic>> render(EditionManifest manifest) async {
    final sections = <String, List<Article>>{};
    if (manifest.articles != null) {
      _addArticles(sections, manifest.articles!);
    } else if (manifest.sections != null) {
      sections.addAll(manifest.sections!);
    } else {
      final prepared = await prepare(manifest);
      _addArticles(
        sections,
        (prepared['articles'] as List)
            .whereType<Map>()
            .map(
              (value) =>
                  _articleFromJson(Map<String, dynamic>.from(value), 'News'),
            )
            .toList(growable: false),
      );
    }
    final outputPath = manifest.outputPath;
    if (outputPath == null || outputPath.trim().isEmpty) {
      throw const FormatException('render requires outputPath');
    }
    Uint8List? font;
    if (manifest.fontPath != null) {
      font = await File(manifest.fontPath!).readAsBytes();
    }
    final file = await EpubBuilder(imageFetcher).build(
      paperName: manifest.paperName,
      date: manifest.date,
      sections: sections,
      outputPath: outputPath,
      template: manifest.template,
      mastheadFont: font,
      editionNumber: manifest.editionNumber,
      introduction: manifest.introduction,
    );
    return {
      'version': 1,
      'jobId': manifest.jobId,
      'outputPath': file.path,
      'template': manifest.template.name,
      'articleCount': sections.values.fold<int>(
        0,
        (sum, list) => sum + list.length,
      ),
    };
  }
}
