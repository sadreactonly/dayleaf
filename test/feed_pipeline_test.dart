import 'dart:convert';
import 'dart:typed_data';

import 'package:dayleaf/dayleaf.dart';
import 'package:dayleaf/src/services/network_safety.dart';
import 'package:test/test.dart';

class _FixtureTransport extends SafeHttpTransport {
  _FixtureTransport(this._fixtures);

  final Map<String, SafeHttpResponse> _fixtures;

  @override
  Future<SafeHttpResponse> get(
    Uri uri, {
    int maxBytes = 3 * 1024 * 1024,
    Map<String, String>? headers,
  }) async {
    final response = _fixtures[uri.toString()];
    if (response == null) {
      throw StateError('No fixture for $uri');
    }
    return response;
  }
}

SafeHttpResponse _textResponse(String url, String body) =>
    SafeHttpResponse(Uri.parse(url), Uint8List.fromList(utf8.encode(body)));

void main() {
  test('parses RSS namespaces, author, image, and GMT date', () async {
    const url = 'https://news.example.test/feed.xml';
    const xml = '''
<rss version="2.0" xmlns:content="http://purl.org/rss/1.0/modules/content/"
    xmlns:dc="http://purl.org/dc/elements/1.1/"
    xmlns:media="http://search.yahoo.com/mrss/">
  <channel><title>Example News</title>
    <item>
      <title>First story</title>
      <link>https://news.example.test/story</link>
      <dc:creator>Alex Editor</dc:creator>
      <pubDate>Thu, 03 Jul 2026 08:15:00 GMT</pubDate>
      <content:encoded><![CDATA[<p>Full story body.</p>]]></content:encoded>
      <media:content url="https://cdn.example.test/lead.jpg" type="image/jpeg"/>
    </item>
  </channel>
</rss>
''';
    final client = RssClient(
      transport: _FixtureTransport({_key(url): _textResponse(url, xml)}),
    );

    final feed = await client.fetchFeed(url, section: 'World');
    final article = feed.articles.single;

    expect(feed.title, 'Example News');
    expect(article.author, 'Alex Editor');
    expect(article.contentHtml, contains('Full story body'));
    expect(article.leadImageUrl, 'https://cdn.example.test/lead.jpg');
    expect(article.publishedAt, DateTime.utc(2026, 7, 3, 8, 15));
    expect(article.section, 'World');
  });

  test('parses Atom links and HTML content', () async {
    const url = 'https://atom.example.test/feed';
    const xml = '''
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>Atom Journal</title>
  <entry>
    <title>Atom entry</title>
    <link rel="alternate" href="https://atom.example.test/entry"/>
    <author><name>Sam Writer</name></author>
    <updated>2026-07-04T10:20:00Z</updated>
    <content type="html"><![CDATA[<p>Readable <b>HTML</b> body.</p>]]></content>
  </entry>
</feed>
''';
    final client = RssClient(
      transport: _FixtureTransport({_key(url): _textResponse(url, xml)}),
    );

    final article = (await client.fetchFeed(url)).articles.single;
    expect(article.title, 'Atom entry');
    expect(article.link, 'https://atom.example.test/entry');
    expect(article.author, 'Sam Writer');
    expect(article.contentHtml, '<p>Readable <b>HTML</b> body.</p>');
    expect(article.publishedAt, DateTime.utc(2026, 7, 4, 10, 20));
  });

  test('extracts article content and resolves relative images', () async {
    const url = 'https://example.test/posts/one';
    final paragraphs = List.filled(
      8,
      '<p>This is a sufficiently long paragraph in the article body so the '
      'reader heuristic can identify it as meaningful content.</p>',
    ).join();
    final html =
        '''
<html><body><article class="post-content">
  <h1>Original headline</h1>
  <img src="/images/lead.jpg">
  $paragraphs
</article></body></html>
''';
    final extractor = ArticleExtractor(
      transport: _FixtureTransport({_key(url): _textResponse(url, html)}),
    );

    final content = await extractor.extract(url);
    expect(content, isNotNull);
    expect(content, contains('https://example.test/images/lead.jpg'));
    expect(content, contains('meaningful content'));
    expect(content, isNot(contains('Original headline')));
  });

  test('returns null when extraction cannot find an article body', () async {
    const url = 'https://example.test/empty';
    final extractor = ArticleExtractor(
      transport: _FixtureTransport({
        _key(url): _textResponse(
          url,
          '<html><body><p>Short page.</p></body></html>',
        ),
      }),
    );

    expect(await extractor.extract(url), isNull);
  });
}

String _key(String url) => url;
