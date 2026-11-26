part of '../epub_builder.dart';

// Plain-text extraction and cleanup of feed text and encoded embeds.
String _plainText(String html) =>
    html_parser
        .parseFragment(html.replaceAll('</p>', '</p> '))
        .text
        ?.replaceAll(RegExp(r'\s+'), ' ')
        .trim() ??
    '';

List<String> _splitLooseParagraphs(String text) {
  final supplied = text
      .split(RegExp(r'\n\s*\n+'))
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList(growable: false);
  if (supplied.length != 1 || supplied.single.length <= 800) {
    return supplied;
  }

  final sentences = <String>[];
  final matcher = RegExp(r'[^.!?…]+[.!?…]+(?:\s+|$)');
  var end = 0;
  for (final match in matcher.allMatches(supplied.single)) {
    sentences.add(match.group(0)!.trim());
    end = match.end;
  }
  final remainder = supplied.single.substring(end).trim();
  if (remainder.isNotEmpty) sentences.add(remainder);
  if (sentences.length < 2) return supplied;

  final paragraphs = <String>[];
  var current = '';
  for (final sentence in sentences) {
    if (current.isNotEmpty &&
        current.length + sentence.length + 1 > 700 &&
        current.length >= 380) {
      paragraphs.add(current);
      current = sentence;
    } else {
      current = current.isEmpty ? sentence : '$current $sentence';
    }
  }
  if (current.isNotEmpty) paragraphs.add(current);
  return paragraphs;
}

String _cleanText(String raw, {bool keepParagraphBreaks = false}) {
  var text = raw.replaceAll(RegExp(r'[﻿​]'), '').replaceAll('\r\n', '\n');
  text = _removeEncodedEmbeds(text);
  text = keepParagraphBreaks
      ? text
            .replaceAll(RegExp(r'[^\S\r\n]+'), ' ')
            .replaceAll(RegExp(r' *\n *'), '\n')
      : text.replaceAll(RegExp(r'\s+'), ' ');
  final lower = text.toLowerCase();
  if ((lower.contains('twitter') || lower.contains('platform.x.com')) &&
      (lower.contains('<blockquote') ||
          lower.contains('<script') ||
          lower.contains('##twitter_'))) {
    return '';
  }
  text = text
      .replaceAll(
        RegExp(
          r'liga šampiona\s*,\s*\d+\.\s*kolo.*$',
          caseSensitive: false,
          dotAll: true,
        ),
        '',
      )
      .replaceAll(RegExp(r'\d{4,}##'), '')
      .replaceAll(RegExp(r'\*{2,}'), '')
      .replaceAll(RegExp(r'##[A-Z][A-Z_]{1,}'), '')
      .replaceAll(
        RegExp(
          r'(?:liga šampiona\s*,\s*\d+\.\s*kolo\s*)?(?:ponedeljak|utorak|sreda|četvrtak|petak|subota|nedelja)?\s*\d{1,2}[.:]\d{2}:\s*\(\d+(?:[.,]\d+)?\)\s*[^()]{1,50}?\s+\(\d+(?:[.,]\d+)?\)\s*[^()]{1,50}?\s+\(\d+(?:[.,]\d+)?\)\s*(?=mozzart\s+relax)',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll(RegExp(r'mozzart\s+relax', caseSensitive: false), '');
  text = text.replaceAll(
    RegExp(
      r'\*{2,}[^*]{0,240}(advert|sponsor|promo|newsletter|subscribe|moz[z]?art relax|dobitni tiket)[^*]{0,240}\*{2,}',
      caseSensitive: false,
    ),
    '',
  );
  final trimmed = text.trim();
  if (RegExp(
    r'^(advertisement|sponsored|promo|newsletter|subscribe)\b',
    caseSensitive: false,
  ).hasMatch(trimmed)) {
    return '';
  }
  return keepParagraphBreaks ? text.trim() : text;
}

/// Removes widgets which arrive as escaped HTML inside an otherwise plain
/// text node. Feed parsers commonly turn `&lt;iframe...&gt;` into text before
/// this sanitizer sees it, so the element-level filtering above cannot
/// catch it.
String _removeEncodedEmbeds(String raw) {
  var text = raw;
  for (var i = 0; i < 3; i++) {
    final decoded = text
        .replaceAll(RegExp(r'&lt;', caseSensitive: false), '<')
        .replaceAll(RegExp(r'&gt;', caseSensitive: false), '>')
        .replaceAll(RegExp(r'&quot;', caseSensitive: false), '"')
        .replaceAll(RegExp(r'&#39;', caseSensitive: false), "'")
        .replaceAll(RegExp(r'&#x27;', caseSensitive: false), "'")
        .replaceAll(RegExp(r'&amp;', caseSensitive: false), '&');
    if (decoded == text) break;
    text = decoded;
  }

  final widgetLike = RegExp(
    r'<iframe\b|widgets\.sofascore\.com|##SOFASCORE_',
    caseSensitive: false,
  ).hasMatch(text);
  if (!widgetLike) return text;

  text = text.replaceAll(
    RegExp(r'<iframe\b[^>]*>[\s\S]*?</iframe\s*>', caseSensitive: false),
    '',
  );
  text = text.replaceAll(
    RegExp(
      r'<div\b[^>]*>\s*standings\s+provided\s+by[\s\S]*?sofascore[\s\S]*?</div\s*>',
      caseSensitive: false,
    ),
    '',
  );
  return text
      .replaceAll(RegExp(r'##SOFASCORE_', caseSensitive: false), '')
      .replaceAll(RegExp(r'##(?=\s|$)'), '')
      .trim();
}
