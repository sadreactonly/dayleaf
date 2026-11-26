part of '../epub_builder.dart';

/// Prepares stable article/image ordering before archive construction.
class _EpubEditionPreparer {
  final ImageFetcher _imageFetcher;

  _EpubEditionPreparer(this._imageFetcher);

  static const _maxImagesPerArticle = 2;
  static const _fetchConcurrency = 6;

  Future<({PreparedEdition edition, Map<String, Uint8List> imageAssets})>
  prepare({
    required String paperName,
    required String title,
    required DateTime date,
    required int editionNumber,
    required Map<String, List<Article>> sections,
    String? introduction,
  }) async {
    final preparedImages = <String, Uint8List>{};

    final orderedArticles = sections.values
        .expand((articles) => articles)
        .toList();
    final bodies = <String>[];
    final articleImages = <List<String>>[];
    final wantedUrls = <String>{};

    for (var i = 0; i < orderedArticles.length; i++) {
      final sanitized = _sanitizeToXhtml(orderedArticles[i].contentHtml);
      bodies.add(sanitized.xhtml);

      final maxImages = i == 0
          ? _maxImagesPerArticle + 1
          : _maxImagesPerArticle;
      final images = <String>[];
      final lead = orderedArticles[i].leadImageUrl;
      if (lead != null && !sanitized.imageUrls.contains(lead)) {
        images.add(lead);
      }
      images.addAll(sanitized.imageUrls);
      final selected = images.take(maxImages).toList(growable: false);
      articleImages.add(selected);
      wantedUrls.addAll(selected);
      for (final dropped in sanitized.imageUrls.skip(maxImages)) {
        bodies[i] = bodies[i].replaceAll(_imgTag(dropped), '');
      }
    }

    final fetched = await _fetchAll(wantedUrls);
    final imageNames = <String, String>{};
    var imageIndex = 0;
    for (final url in wantedUrls) {
      final bytes = fetched[url];
      if (bytes == null) continue;
      final name = 'images/img_$imageIndex.jpg';
      imageNames[url] = name;
      preparedImages[name] = bytes;
      imageIndex++;
    }

    String? imageFor(int index) {
      for (final url in articleImages[index]) {
        final name = imageNames[url];
        if (name != null) return name;
      }
      return null;
    }

    for (var i = 0; i < orderedArticles.length; i++) {
      for (final url in articleImages[i]) {
        final name = imageNames[url];
        bodies[i] = bodies[i].replaceAll(
          _imgTag(url),
          name == null
              ? ''
              : '<div class="figure"><img src="$name" alt=""/></div>',
        );
      }
    }

    var articleIndex = 0;
    final preparedSections = <PreparedSection>[];
    for (final entry in sections.entries) {
      final preparedArticles = <PreparedArticle>[];
      for (final article in entry.value) {
        final body = bodies[articleIndex];
        preparedArticles.add(
          PreparedArticle(
            index: articleIndex,
            title: article.title,
            sourceTitle: article.sourceTitle,
            section: article.section,
            bodyXhtml: body,
            bodyText: _plainText(body),
            deckText: article.deck,
            author: article.author,
            link: article.link,
            publishedAt: article.publishedAt,
            topImagePath: imageFor(articleIndex),
            aiEdited: article.aiEdited,
          ),
        );
        articleIndex++;
      }
      preparedSections.add(
        PreparedSection(title: entry.key, articles: preparedArticles),
      );
    }

    return (
      edition: PreparedEdition(
        paperName: paperName,
        title: title,
        dateLine: DateFormat('EEEE, MMMM d, y').format(date),
        editionNumber: editionNumber,
        introduction: introduction,
        sections: preparedSections,
      ),
      imageAssets: preparedImages,
    );
  }

  Future<Map<String, Uint8List>> _fetchAll(Set<String> urls) async {
    final result = <String, Uint8List>{};
    final queue = urls.toList(growable: false);
    for (var i = 0; i < queue.length; i += _fetchConcurrency) {
      final chunk = queue.sublist(
        i,
        math.min(i + _fetchConcurrency, queue.length),
      );
      final fetched = await Future.wait(
        chunk.map(_imageFetcher.fetchProcessed),
      );
      for (var j = 0; j < chunk.length; j++) {
        final bytes = fetched[j];
        if (bytes != null) {
          result[chunk[j]] = bytes;
        }
      }
    }
    return result;
  }
}
