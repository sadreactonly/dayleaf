/// A single article fetched from an RSS/Atom feed.
class Article {
  /// Headline.
  final String title;

  /// Link to the original article.
  final String? link;

  /// Author/byline, if the feed provides one.
  final String? author;

  /// Name of the source feed (e.g. "The Verge").
  final String sourceTitle;

  /// Newspaper section the source belongs to.
  final String section;

  /// Publication date, if the feed provides one.
  final DateTime? publishedAt;

  /// Article body HTML: full text extracted from [link] when available,
  /// otherwise the feed's own content (content:encoded or description).
  final String contentHtml;

  /// Optional AI-written standfirst. Renderers decide where it appears.
  final String? deck;

  /// Lead image URL from the feed (media:content/thumbnail or enclosure).
  final String? leadImageUrl;

  /// Whether the backend editorial pass changed this article.
  final bool aiEdited;

  const Article({
    required this.title,
    required this.sourceTitle,
    required this.section,
    required this.contentHtml,
    this.deck,
    this.link,
    this.author,
    this.publishedAt,
    this.leadImageUrl,
    this.aiEdited = false,
  });

  /// Copy with a replaced body (used after full-text extraction).
  Article withContent(String html) => Article(
    title: title,
    sourceTitle: sourceTitle,
    section: section,
    contentHtml: html,
    deck: deck,
    link: link,
    author: author,
    publishedAt: publishedAt,
    leadImageUrl: leadImageUrl,
    aiEdited: aiEdited,
  );
}
