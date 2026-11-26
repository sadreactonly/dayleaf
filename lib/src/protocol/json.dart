part of '../../dayleaf.dart';

Map<String, List<Article>> _sectionsFromJson(Map<String, dynamic> json) {
  final result = <String, List<Article>>{};
  for (final entry in json.entries) {
    final values = entry.value is List ? entry.value as List : const [];
    result[entry.key] = values
        .whereType<Map>()
        .map(
          (value) =>
              _articleFromJson(Map<String, dynamic>.from(value), entry.key),
        )
        .toList(growable: false);
  }
  return result;
}

Article _articleFromJson(Map<String, dynamic> json, String fallbackSection) =>
    Article(
      title: json['title'] as String? ?? 'Untitled',
      sourceTitle: json['sourceTitle'] as String? ?? 'Unknown source',
      section: json['section'] as String? ?? fallbackSection,
      contentHtml: json['contentHtml'] as String? ?? '',
      deck: json['deck'] as String?,
      link: json['link'] as String?,
      author: json['author'] as String?,
      publishedAt: DateTime.tryParse(json['publishedAt'] as String? ?? ''),
      leadImageUrl: json['leadImageUrl'] as String?,
      aiEdited: json['aiEdited'] as bool? ?? false,
    );

Map<String, dynamic> _articleJson(Article article) => {
  'title': article.title,
  'sourceTitle': article.sourceTitle,
  'section': article.section,
  'contentHtml': article.contentHtml,
  if (article.deck != null) 'deck': article.deck,
  if (article.link != null) 'link': article.link,
  if (article.author != null) 'author': article.author,
  if (article.publishedAt != null)
    'publishedAt': article.publishedAt!.toIso8601String(),
  if (article.leadImageUrl != null) 'leadImageUrl': article.leadImageUrl,
  if (article.aiEdited) 'aiEdited': true,
};
