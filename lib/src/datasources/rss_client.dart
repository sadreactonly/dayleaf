import 'package:xml/xml.dart';

import '../models/article.dart';
import '../services/network_safety.dart';

/// Result of fetching one feed.
class FetchedFeed {
  final String title;
  final List<Article> articles;

  const FetchedFeed({required this.title, required this.articles});
}

/// Fetches and parses RSS 2.0 and Atom feeds.
class RssClient {
  final SafeHttpTransport _transport;

  RssClient({SafeHttpTransport? transport})
    : _transport = transport ?? const SafeHttpTransport();

  /// Fetch a feed and parse its articles.
  ///
  /// [sourceTitle] and [section] are stamped onto each article; when
  /// [sourceTitle] is null the feed's own title is used.
  Future<FetchedFeed> fetchFeed(
    String url, {
    String? sourceTitle,
    String section = 'News',
    int maxArticles = 10,
  }) async {
    final response = await _transport.get(
      Uri.parse(url),
      maxBytes: 2 * 1024 * 1024,
    );
    final document = XmlDocument.parse(response.text);

    final rss = document.findAllElements('channel').firstOrNull;
    if (rss != null) {
      return _parseRss(rss, sourceTitle, section, maxArticles);
    }

    final atom = document.findAllElements('feed').firstOrNull;
    if (atom != null) {
      return _parseAtom(atom, sourceTitle, section, maxArticles);
    }

    throw const FormatException('Not a recognizable RSS or Atom feed');
  }

  FetchedFeed _parseRss(
    XmlElement channel,
    String? sourceTitle,
    String section,
    int maxArticles,
  ) {
    final feedTitle =
        sourceTitle ?? _text(channel, 'title') ?? 'Unknown source';

    final articles = channel.findElements('item').take(maxArticles).map((item) {
      final content = _text(item, 'encoded') ?? _text(item, 'description');
      return Article(
        title: _text(item, 'title') ?? 'Untitled',
        link: _text(item, 'link'),
        author: _text(item, 'creator') ?? _text(item, 'author'),
        sourceTitle: feedTitle,
        section: section,
        publishedAt: _parseDate(_text(item, 'pubDate')),
        contentHtml: content ?? '',
        leadImageUrl: _imageUrl(item),
      );
    }).toList();

    return FetchedFeed(title: feedTitle, articles: articles);
  }

  FetchedFeed _parseAtom(
    XmlElement feed,
    String? sourceTitle,
    String section,
    int maxArticles,
  ) {
    final feedTitle = sourceTitle ?? _text(feed, 'title') ?? 'Unknown source';

    final articles = feed.findElements('entry').take(maxArticles).map((entry) {
      final link = entry
          .findElements('link')
          .where(
            (l) =>
                l.getAttribute('rel') == null ||
                l.getAttribute('rel') == 'alternate',
          )
          .firstOrNull
          ?.getAttribute('href');
      final author = entry
          .findElements('author')
          .firstOrNull
          ?.findElements('name')
          .firstOrNull
          ?.innerText
          .trim();
      final content = _text(entry, 'content') ?? _text(entry, 'summary');
      return Article(
        title: _text(entry, 'title') ?? 'Untitled',
        link: link,
        author: author,
        sourceTitle: feedTitle,
        section: section,
        publishedAt: _parseDate(
          _text(entry, 'published') ?? _text(entry, 'updated'),
        ),
        contentHtml: content ?? '',
        leadImageUrl: _imageUrl(entry),
      );
    }).toList();

    return FetchedFeed(title: feedTitle, articles: articles);
  }

  /// Find a lead image URL: media:content / media:thumbnail (searched at
  /// any depth to cover media:group) or an image enclosure.
  String? _imageUrl(XmlElement item) {
    for (final el in item.descendantElements) {
      final local = el.name.local;
      if (local == 'content' || local == 'thumbnail') {
        final url = el.getAttribute('url');
        if (url == null) continue;
        final medium = el.getAttribute('medium');
        final type = el.getAttribute('type');
        final looksLikeImage =
            medium == 'image' ||
            (type?.startsWith('image/') ?? false) ||
            RegExp(
              r'\.(jpe?g|png|webp|gif)(\?|$)',
              caseSensitive: false,
            ).hasMatch(url);
        if (looksLikeImage) return url;
      }
      if (local == 'enclosure') {
        final url = el.getAttribute('url');
        final type = el.getAttribute('type') ?? '';
        if (url != null && type.startsWith('image/')) return url;
      }
    }
    return null;
  }

  /// Get trimmed text of the first child element with [localName],
  /// ignoring namespace prefixes (matches both `title` and `dc:creator`).
  String? _text(XmlElement parent, String localName) {
    for (final child in parent.childElements) {
      if (child.name.local == localName) {
        final value = child.innerText.trim();
        return value.isEmpty ? null : value;
      }
    }
    return null;
  }

  DateTime? _parseDate(String? raw) {
    if (raw == null) return null;

    // ISO 8601 (Atom)
    final iso = DateTime.tryParse(raw);
    if (iso != null) return iso;

    // RFC 822 (RSS), e.g. "Thu, 03 Jul 2026 08:15:00 GMT"
    final match = RegExp(
      r'(\d{1,2})\s+(\w{3})\s+(\d{4})\s+(\d{2}):(\d{2})(?::(\d{2}))?',
    ).firstMatch(raw);
    if (match == null) return null;

    const months = {
      'Jan': 1,
      'Feb': 2,
      'Mar': 3,
      'Apr': 4,
      'May': 5,
      'Jun': 6,
      'Jul': 7,
      'Aug': 8,
      'Sep': 9,
      'Oct': 10,
      'Nov': 11,
      'Dec': 12,
    };
    final month = months[match.group(2)];
    if (month == null) return null;

    return DateTime.utc(
      int.parse(match.group(3)!),
      month,
      int.parse(match.group(1)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.tryParse(match.group(6) ?? '') ?? 0,
    );
  }
}
