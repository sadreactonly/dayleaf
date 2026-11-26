import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'network_safety.dart';

/// Fetches an article's web page and extracts the main content
/// (Readability-style heuristic).
///
/// Returns cleaned HTML with image URLs resolved to absolute; returns null
/// when the page can't be fetched or no convincing article body is found
/// (paywalls, JS-only pages) so callers can fall back to the feed content.
class ArticleExtractor {
  final SafeHttpTransport _transport;

  ArticleExtractor({SafeHttpTransport? transport})
    : _transport = transport ?? const SafeHttpTransport();

  /// Minimum plain-text length for a candidate to count as an article body.
  static const _minContentLength = 400;

  static final _junkPattern = RegExp(
    r'comment|sidebar|footer|header|navbar|promo|related|share|social|'
    r'newsletter|subscribe|cookie|banner|widget|menu|breadcrumb|paywall|'
    r'\bad\b|advert',
    caseSensitive: false,
  );

  static final _contentHint = RegExp(
    r'article|content|post|story|body|main|entry|text',
    caseSensitive: false,
  );

  Future<String?> extract(String url) async {
    try {
      final response = await _transport.get(
        Uri.parse(url),
        maxBytes: 3 * 1024 * 1024,
        headers: {'User-Agent': 'Mozilla/5.0 (compatible; Dayleaf/0.1)'},
      );
      final rawHtml = response.text;

      final document = html_parser.parse(rawHtml);
      _stripJunk(document);

      final candidate = _bestCandidate(document);
      if (candidate == null) return null;

      _stripArticleChrome(candidate);
      _resolveImages(candidate, url);
      return candidate.innerHtml;
    } catch (_) {
      return null;
    }
  }

  void _stripJunk(dom.Document document) {
    document
        .querySelectorAll(
          'script, style, nav, aside, footer, form, noscript, iframe, '
          'svg, button, input, select, video, audio, header',
        )
        .forEach((e) => e.remove());

    // Remove elements whose class/id screams boilerplate — unless they also
    // look like the content container itself.
    for (final element in document.querySelectorAll('[class], [id]')) {
      final hint = '${element.className} ${element.id}';
      if (_junkPattern.hasMatch(hint) && !_contentHint.hasMatch(hint)) {
        element.remove();
      }
    }
  }

  dom.Element? _bestCandidate(dom.Document document) {
    // <article> wins outright if it has enough text.
    final articleTag = document.querySelector('article');
    if (articleTag != null && _textLength(articleTag) >= _minContentLength) {
      return articleTag;
    }

    dom.Element? best;
    var bestScore = 0.0;
    for (final element in document.querySelectorAll('main, div, section')) {
      // Score by directly-contained paragraph text so wrappers don't
      // out-score the real content container.
      var score = 0.0;
      for (final child in element.children) {
        if (child.localName == 'p') {
          score += child.text.trim().length;
        }
      }
      if (score == 0) continue;

      final hint = '${element.className} ${element.id}';
      if (_contentHint.hasMatch(hint)) {
        score *= 1.5;
      }

      if (score > bestScore) {
        bestScore = score;
        best = element;
      }
    }

    if (best == null || _textLength(best) < _minContentLength) return null;
    return best;
  }

  int _textLength(dom.Element element) =>
      element.text.replaceAll(RegExp(r'\s+'), ' ').trim().length;

  static final _chromePattern = RegExp(
    r'byline|author|meta|timestamp|posted|published|date|credit|caption|'
    r'kicker|tags|topics|disclosure|disclaimer|affiliate',
    caseSensitive: false,
  );

  /// Remove article chrome that duplicates what we render ourselves:
  /// the page's own headline, byline rows, timestamps, image credits.
  void _stripArticleChrome(dom.Element candidate) {
    candidate.querySelectorAll('h1, time').forEach((e) => e.remove());
    for (final element in candidate.querySelectorAll('[class], [id]')) {
      final hint = '${element.className} ${element.id}';
      // Only remove small elements — never a container holding real text.
      if (_chromePattern.hasMatch(hint) && _textLength(element) < 200) {
        element.remove();
      }
    }

    // Sites repeat blocks (disclosures, deks) for desktop/mobile layouts;
    // keep only the first occurrence of any repeated paragraph. Also drop
    // author-bio remnants: once the author-name element is stripped, the
    // bio paragraph is left starting mid-sentence ("is a senior reporter…").
    final seen = <String>{};
    final bioRemnant = RegExp(r'^(is|was|are|has been)\s(a|an|the)\s');
    for (final p in candidate.querySelectorAll('p')) {
      final text = p.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (bioRemnant.hasMatch(text) && text.length < 500) {
        p.remove();
        continue;
      }
      if (text.length < 40) continue;
      if (!seen.add(text)) {
        p.remove();
      }
    }
  }

  /// Make image URLs absolute and undo common lazy-loading tricks.
  void _resolveImages(dom.Element root, String pageUrl) {
    final base = Uri.tryParse(pageUrl);
    for (final img in root.querySelectorAll('img')) {
      var src = img.attributes['src'] ?? '';
      // Lazy-loading: real URL often lives in data-src / data-original,
      // or in srcset when src is a placeholder.
      if (src.isEmpty || src.startsWith('data:')) {
        src =
            img.attributes['data-src'] ??
            img.attributes['data-original'] ??
            (img.attributes['srcset'] ?? '')
                .split(',')
                .first
                .trim()
                .split(' ')
                .first;
      }
      if (src.isEmpty || base == null) {
        img.attributes['src'] = '';
        continue;
      }
      final resolved = base.resolve(src).toString();
      img.attributes['src'] = resolved;
    }
  }
}
