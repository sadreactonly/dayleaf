part of '../../dayleaf.dart';

/// Applies bounded, source-aware editorial selection to prepared sections.
///
/// This remains a private library helper: callers configure the behavior via
/// [EditionCuration], while [EditionEngine] owns when preparation runs.
void _applyCuration(
  Map<String, List<Article>> sections,
  EditionCuration settings,
  DateTime editionDate,
) {
  if (sections.isEmpty) return;
  var candidates = sections.values.expand((items) => items).toList();
  final cutoff = settings.maxAgeHours > 0
      ? editionDate.subtract(Duration(hours: settings.maxAgeHours))
      : null;
  if (cutoff != null) {
    candidates = candidates
        .where(
          (article) =>
              article.publishedAt == null ||
              !article.publishedAt!.isBefore(cutoff),
        )
        .toList();
  }
  candidates.sort(
    (a, b) => (b.publishedAt ?? DateTime(2000)).compareTo(
      a.publishedAt ?? DateTime(2000),
    ),
  );
  if (settings.deduplicate) {
    final seen = <String>{};
    candidates = candidates.where((article) {
      final key = article.title
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
          .trim();
      if (key.isEmpty || seen.contains(key)) return false;
      seen.add(key);
      return true;
    }).toList();
  }
  final sourceCounts = <String, int>{};
  final selected = <Article>[];
  var words = 0;
  for (final article in candidates) {
    if (settings.maxArticles > 0 && selected.length >= settings.maxArticles) {
      break;
    }
    final source = article.sourceTitle.toLowerCase();
    if (settings.maxPerSource > 0 &&
        (sourceCounts[source] ?? 0) >= settings.maxPerSource) {
      continue;
    }
    final articleWords = _wordCount(article.contentHtml);
    if (settings.maxWords > 0 &&
        selected.isNotEmpty &&
        words + articleWords > settings.maxWords) {
      continue;
    }
    selected.add(article);
    sourceCounts[source] = (sourceCounts[source] ?? 0) + 1;
    words += articleWords;
  }
  final buckets = <String, List<Article>>{};
  for (final article in selected) {
    buckets.putIfAbsent(article.section, () => []).add(article);
  }
  sections
    ..clear()
    ..addAll(buckets);
}

int _wordCount(String html) => html
    .replaceAll(RegExp(r'<[^>]+>'), ' ')
    .trim()
    .split(RegExp(r'\s+'))
    .where((word) => word.isNotEmpty)
    .length;
