part of '../epub_builder.dart';

// Allowed markup, unsafe-element removal, and inline image placeholders.
const _keptTags = {
  'p',
  'br',
  'a',
  'em',
  'i',
  'strong',
  'b',
  'blockquote',
  'ul',
  'ol',
  'li',
  'code',
  'pre',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
};

({String xhtml, List<String> imageUrls}) _sanitizeToXhtml(String rawHtml) {
  final fragment = html_parser.parseFragment(rawHtml);
  final buffer = StringBuffer();
  final imageUrls = <String>[];
  for (final node in fragment.nodes) {
    if (node is dom.Text) {
      _writeLooseTextParagraphs(node.text, buffer);
    } else {
      _writeNode(node, buffer, imageUrls);
    }
  }
  var result = buffer.toString().trim();
  if (result.isEmpty) {
    result =
        '<p><em>No content available. Read the full story at the source.</em></p>';
  }
  return (xhtml: result, imageUrls: imageUrls);
}

void _writeNode(dom.Node node, StringBuffer buffer, List<String> imageUrls) {
  if (node is dom.Text) {
    final text = _cleanText(node.text);
    if (text.isNotEmpty) buffer.write(_esc(text));
    return;
  }
  if (node is! dom.Element) return;

  var tag = node.localName ?? '';
  if (const {
    'script',
    'style',
    'iframe',
    'video',
    'audio',
    'svg',
    'form',
    'button',
    'noscript',
  }.contains(tag)) {
    return;
  }
  if (_isDiscardedElement(node)) return;

  if (tag == 'img') {
    final src = node.attributes['src'] ?? '';
    if ((src.startsWith('http://') || src.startsWith('https://')) &&
        !imageUrls.contains(src)) {
      imageUrls.add(src);
      buffer.write(_imgTag(src));
    }
    return;
  }

  if (tag == 'figcaption') {
    final caption = StringBuffer();
    for (final child in node.nodes) {
      _writeNode(child, caption, imageUrls);
    }
    if (caption.isNotEmpty) {
      buffer
        ..write('<p class="caption">')
        ..write(caption)
        ..write('</p>');
    }
    return;
  }

  if (!_keptTags.contains(tag)) {
    final needsBoundary = _blockTags.contains(tag);
    final children = StringBuffer();
    for (final child in node.nodes) {
      _writeNode(child, children, imageUrls);
    }
    final content = children.toString().trim();
    if (content.isEmpty) return;
    if (needsBoundary && !_hasBlockMarkup(content)) {
      buffer.write('<p>$content</p>');
    } else {
      if (needsBoundary) buffer.write(' ');
      buffer.write(content);
      if (needsBoundary) buffer.write(' ');
    }
    return;
  }

  if (tag.length == 2 && tag[0] == 'h') {
    tag = 'h3';
  }

  if (tag == 'br') {
    buffer.write('<br/>');
    return;
  }

  var attrs = '';
  if (tag == 'a') {
    final href = node.attributes['href'] ?? '';
    if (href.startsWith('http://') || href.startsWith('https://')) {
      attrs = ' href="${_esc(href)}"';
    }
  }

  final children = StringBuffer();
  for (final child in node.nodes) {
    _writeNode(child, children, imageUrls);
  }
  if (children.isEmpty && tag != 'br') return;
  buffer
    ..write('<$tag$attrs>')
    ..write(children)
    ..write('</$tag>');
}

const _blockTags = {
  'article',
  'div',
  'main',
  'section',
  'header',
  'footer',
  'figure',
};

bool _isDiscardedElement(dom.Element node) {
  final signature = [
    node.localName ?? '',
    node.attributes['class'] ?? '',
    node.attributes['id'] ?? '',
    node.attributes['href'] ?? '',
    node.attributes['src'] ?? '',
  ].join(' ').toLowerCase();
  const socialMarkers = [
    'twitter-tweet',
    'platform.twitter',
    'twitter.com',
    'x.com/',
    'instagram-media',
    'instagram.com',
    'tiktok-embed',
    'tiktok.com',
    'fb-post',
    'facebook.com/plugins',
    'oembed',
  ];
  if (socialMarkers.any(signature.contains)) return true;

  final chrome = RegExp(
    r'(^|[-_\\s])(ad|ads|advert|advertisement|sponsored|promo|newsletter|subscribe|related|outbrain|taboola)([-_\\s]|$)',
  );
  return chrome.hasMatch(signature);
}

bool _hasBlockMarkup(String text) =>
    RegExp(r'<(?:p|h3|blockquote|ul|ol|li|pre|img)(?:\s|/|>)').hasMatch(text);

void _writeLooseTextParagraphs(String raw, StringBuffer buffer) {
  final text = _cleanText(raw, keepParagraphBreaks: true);
  for (final paragraph in _splitLooseParagraphs(text)) {
    buffer.write('<p>${_esc(paragraph)}</p>');
  }
}
