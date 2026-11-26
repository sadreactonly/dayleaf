part of '../edition_template_renderers.dart';

class PreparedEdition {
  final String paperName;
  final String title;
  final String dateLine;
  final int editionNumber;
  final String? introduction;
  final List<PreparedSection> sections;

  const PreparedEdition({
    required this.paperName,
    required this.title,
    required this.dateLine,
    required this.editionNumber,
    this.introduction,
    required this.sections,
  });

  List<PreparedArticle> get articles =>
      sections.expand((section) => section.articles).toList(growable: false);

  int get articleCount => articles.length;

  int get sectionCount => sections.length;

  /// These are edition locations, rather than physical e-reader page numbers.
  /// Reflowable readers choose their own pagination, but the locations stay
  /// stable in the EPUB spine and make the contents page useful everywhere.
  int pageForSection(PreparedSection section) {
    var page = 3; // Cover, then contents.
    for (final candidate in sections) {
      if (identical(candidate, section)) return page;
      page += 1 + candidate.articles.length;
    }
    return page;
  }

  int pageForArticle(PreparedArticle article) {
    for (final section in sections) {
      final position = section.articles.indexOf(article);
      if (position >= 0) return pageForSection(section) + 1 + position;
    }
    return 3;
  }
}

class PreparedSection {
  final String title;
  final List<PreparedArticle> articles;

  const PreparedSection({required this.title, required this.articles});

  String get summary {
    if (articles.isEmpty) {
      return 'No stories available.';
    }

    final lead = articles.first;
    final leadDeck = lead.deck(180);
    if (leadDeck.isEmpty) {
      return '${articles.length} stories curated for this section.';
    }
    return leadDeck;
  }
}

class PreparedArticle {
  final int index;
  final String title;
  final String sourceTitle;
  final String section;
  final String bodyXhtml;
  final String bodyText;
  final String? deckText;
  final String? author;
  final String? link;
  final DateTime? publishedAt;
  final String? topImagePath;
  final bool aiEdited;

  const PreparedArticle({
    required this.index,
    required this.title,
    required this.sourceTitle,
    required this.section,
    required this.bodyXhtml,
    required this.bodyText,
    this.deckText,
    required this.author,
    required this.link,
    required this.publishedAt,
    required this.topImagePath,
    this.aiEdited = false,
  });

  String href() => 'art_$index.xhtml';

  String byline() {
    final parts = <String>[
      if (aiEdited) 'AI-assisted edit',
      if (author != null && author!.trim().isNotEmpty) 'By ${author!.trim()}',
      sourceTitle,
      if (publishedAt != null)
        DateFormat('MMM d, HH:mm').format(publishedAt!.toLocal()),
    ];
    return parts.join(' · ');
  }

  String get aiLabel => aiEdited ? 'AI-assisted edit · ' : '';

  String openingParagraphs(int count, {int maxChars = 900}) {
    final matches = RegExp(
      r'<p( [^>]*)?>(.*?)</p>',
      dotAll: true,
    ).allMatches(bodyXhtml).take(count).map((m) => m.group(0)!).toList();
    var result = matches.join();
    if (result.length > maxChars && matches.isNotEmpty) {
      result = matches.first;
    }
    return result;
  }

  String deck(int maxChars) {
    if (deckText != null && deckText!.trim().isNotEmpty) {
      return _truncate(_collapseWhitespace(deckText!), maxChars);
    }
    var text = _collapseWhitespace(bodyText);
    if (text.toLowerCase().startsWith(title.toLowerCase())) {
      text = text.substring(title.length).trimLeft();
    }
    return _truncate(text, maxChars);
  }

  String deckIfFresh(int maxChars) {
    final deckText = deck(maxChars);
    if (deckText.isEmpty) return '';
    final openingText = _collapseWhitespace(
      _stripTags(openingParagraphs(1)),
    ).toLowerCase();
    final start = deckText
        .substring(0, math.min(60, deckText.length))
        .toLowerCase();
    if (openingText.startsWith(start)) return '';
    return deckText;
  }

  String bodyExcerpt(int maxChars) {
    final text = _collapseWhitespace(
      _stripTags(openingParagraphs(2).replaceAll('</p>', '</p> ')),
    );
    if (text.length < 40) return deck(maxChars);
    return _truncate(text, maxChars);
  }

  static String _stripTags(String html) =>
      html.replaceAll(RegExp(r'<[^>]+>'), ' ').trim();

  static String _collapseWhitespace(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _truncate(String text, int maxChars) {
    if (text.length <= maxChars) return text;
    final cut = text.substring(0, maxChars);
    final breakIndex = cut.lastIndexOf(' ');
    if (breakIndex <= 0) return '$cut…';
    return '${cut.substring(0, breakIndex)}…';
  }
}
