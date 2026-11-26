part of '../edition_template_renderers.dart';

class ClassicNewspaperRenderer extends EditionTemplateRenderer {
  const ClassicNewspaperRenderer();

  @override
  bool get usesMastheadFont => false;

  @override
  String buildFrontPage(PreparedEdition edition) {
    final articles = edition.articles;
    if (articles.isEmpty) return '';

    final hero = articles.first;
    final secondary = articles.skip(1).take(3).toList(growable: false);
    final buffer = StringBuffer()
      ..write(_classicMasthead(edition))
      ..write(_frontIntroduction(edition))
      // Keep this as a visual anchor for older readers, but do not repeat the
      // story and section counts already printed in the masthead.
      ..write(_frontLedger(edition))
      ..write('<div class="front-package">')
      ..write('<div class="hero-package">');

    if (hero.topImagePath != null) {
      buffer.write(
        '<div class="figure front-figure"><a href="${hero.href()}"><img src="${_esc(hero.topImagePath!)}" alt=""/></a></div>',
      );
    }
    buffer
      ..write('<p class="kicker">${_esc(hero.section)}</p>')
      ..write(
        '<h2 class="hero-headline"><a href="${hero.href()}">${_esc(hero.title)}</a></h2>',
      );

    final deck = hero.deck(200);
    if (deck.isNotEmpty) {
      buffer.write('<p class="deck">${_esc(deck)}</p>');
    }
    buffer
      ..write('<p class="byline">${_esc(hero.byline())}</p>')
      ..write(
        '<p class="jump"><a href="${hero.href()}">Continued inside »</a></p>',
      )
      ..write('</div>');

    if (secondary.isNotEmpty) {
      buffer.write(
        '<div class="headline-index"><p class="strip-title">Headlines inside</p>',
      );
    }
    for (final article in secondary) {
      buffer.write('''
<div class="front-story">
<p class="inside-section">${_esc(article.section)}</p>
${article.topImagePath == null ? '' : '<div class="figure"><a href="${article.href()}"><img src="${_esc(article.topImagePath!)}" alt=""/></a></div>'}
<h3 class="headline-index-line"><a href="${article.href()}">${_esc(article.title)}</a></h3>
${article.deck(120).isEmpty ? '' : '<p class="front-story-deck">${_esc(article.deck(120))}</p>'}
<p class="front-story-source">${_esc(article.aiLabel)}${_esc(article.sourceTitle)}</p>
</div>
''');
    }
    if (secondary.isNotEmpty) {
      buffer.write('</div>');
    }

    buffer.write(
      '<div class="section-ledger"><p class="strip-title">Sections</p>',
    );
    for (final section in edition.sections) {
      buffer.write(
        '<p class="section-ledger-line"><a href="${_sectionHref(edition, section)}"><span class="ledger-name">${_esc(section.title)}</span></a> · <span class="ledger-count">${section.articles.length} stories</span></p>',
      );
    }
    buffer.write('</div>');

    // Close the single-column front package opened before the lead story.
    buffer.write('</div>');
    buffer.write(
      '<p class="folio-foot"><a href="contents.xhtml">Explore all ${edition.articleCount} stories »</a></p>',
    );
    return buffer.toString();
  }

  @override
  String buildSectionPage(PreparedEdition edition, PreparedSection section) {
    final buffer = StringBuffer()
      ..write(
        '<p class="folio-line">${_esc(edition.paperName)} · ${_esc(edition.dateLine)}</p>',
      )
      ..write(
        '<p class="section-nav"><a href="front.xhtml">Front page</a> · ${_esc(section.title)}</p>',
      )
      ..write('<h1 class="section-title">${_esc(section.title)}</h1>')
      ..write('<p class="section-summary">${_esc(section.summary)}</p>');

    if (section.articles.isNotEmpty) {
      buffer.write('<div class="section-list">');
      for (final article in section.articles) {
        buffer.write('''
<div class="section-story">
  <h2 class="section-lead-headline"><a href="${article.href()}">${_esc(article.title)}</a></h2>
  <p class="byline">${_esc(article.byline())}</p>
  <p class="section-lead-text">${_esc(article.bodyExcerpt(420))}</p>
  <p class="jump"><a href="${article.href()}">Full story »</a></p>
</div>
''');
      }
      buffer.write('</div>');
    }

    return buffer.toString();
  }

  @override
  String buildArticlePage(PreparedEdition edition, PreparedArticle article) {
    final deckText = article.deckIfFresh(180);
    final deck = deckText.isEmpty
        ? ''
        : '<p class="deck">${_esc(deckText)}</p>';
    final sourceLink = article.link == null
        ? ''
        : '<p class="source-link"><a href="${_esc(article.link!)}">Read the original article</a></p>';
    final topFigure = article.topImagePath == null
        ? ''
        : '<div class="figure"><img src="${article.topImagePath}" alt=""/></div>';

    return '''
<p class="folio-line">${_esc(edition.paperName)} · ${_esc(edition.dateLine)}</p>
<p class="article-folio"><a href="front.xhtml">Front page</a> · <a href="${_sectionHref(edition, edition.sections.firstWhere((s) => s.title == article.section, orElse: () => edition.sections.first))}">${_esc(article.section)}</a></p>
<p class="kicker">${_esc(article.section)} · ${_esc(article.sourceTitle)}</p>
<h1 class="headline">${_esc(article.title)}</h1>
${article.aiEdited ? '<p class="ai-notice">AI-assisted edit</p>' : ''}
$deck
<p class="byline">${_esc(article.byline())}</p>
<hr class="headline-rule"/>
$topFigure
<div class="article-body">${article.bodyXhtml}</div>
<p class="end-mark">&#9632;</p>
$sourceLink
''';
  }

  @override
  String buildStylesCss({required bool hasMastheadFont}) {
    return '''
${_sharedCss()}
body { font-family: serif; line-height: 1.42; margin: 0.75em; text-align: justify; }
.masthead { text-align: center; margin-bottom: 0.45em; }
.ear-line { border-top: 1px solid #000; border-bottom: 1px solid #000; font-size: 0.62em; letter-spacing: 0.18em; text-transform: uppercase; padding: 0.25em 0; margin: 0 0 0.3em 0; }
.paper-name { font-family: Georgia, "Times New Roman", serif; font-size: 2.75em; line-height: 1; font-weight: bold; text-transform: uppercase; margin: 0.12em 0; letter-spacing: -0.04em; }
.paper-promise { border-top: 1px solid #000; border-bottom: 1px solid #000; padding: 0.28em 0; font-size: 0.58em; letter-spacing: 0.12em; text-transform: uppercase; margin: 0.3em 0; }
.front-figure { margin: 0 0 0.7em; }
.hero-package .hero-headline { text-align: center; line-height: 1.08; font-size: 2.15em; }
.hero-package .deck, .hero-package .byline, .hero-package .kicker { text-align: center; }
.front-story { display: inline-block; vertical-align: top; width: 30%; margin: 0 2% 0.6em 0; text-align: left; page-break-inside: avoid; break-inside: avoid; }
.front-story .headline-index-line { font-size: 1.05em; line-height: 1.15; margin: 0.3em 0; }
.front-story-deck { font-size: 0.85em; line-height: 1.35; margin: 0.25em 0; }
.front-story-source { font-size: 0.65em; margin: 0.4em 0; }
@media screen and (max-width: 480px) {
  .paper-name { font-size: 2.35em; }
  .front-story { display: block; width: auto; margin: 0 0 0.8em; padding-bottom: 0.6em; border-bottom: 1px solid #777; }
}
.vol-line { border-top: 3px double #000; border-bottom: 1px solid #000; font-size: 0.7em; letter-spacing: 0.14em; text-transform: uppercase; padding: 0.32em 0; margin: 0.35em 0 0 0; }
.front-ledger { border-bottom: 1px solid #000; padding: 0.18em 0 0.28em 0; margin-bottom: 0.55em; }
.ledger-left, .ledger-right { width: 48%; font-size: 0.68em; text-transform: uppercase; letter-spacing: 0.16em; }
.ledger-left { display: inline; text-align: left; }
.ledger-right { float: none; text-align: right; }
.kicker { text-transform: uppercase; font-size: 0.72em; letter-spacing: 0.25em; font-weight: bold; margin: 0 0 0.15em 0; text-align: left; }
.hero-headline { font-size: 2.2em; line-height: 1.02; margin: 0.08em 0 0.16em 0; text-align: left; font-weight: bold; }
.deck { font-size: 1.12em; font-style: italic; margin: 0.25em 0 0.3em 0; line-height: 1.3; text-align: left; }
.editor-introduction { border-top: 3px double #000; border-bottom: 1px solid #000; margin: 0.45em 0 0.65em; padding: 0.42em 0 0.5em; text-align: left; }
.editor-label { font-size: 0.68em; text-transform: uppercase; letter-spacing: 0.12em; margin: 0 0 0.25em; font-weight: bold; }
.editor-introduction p:last-child { margin: 0; }
.byline { font-size: 0.76em; text-transform: uppercase; letter-spacing: 0.1em; margin: 0.25em 0 0.4em 0; text-align: left; }
.headline-rule { border: none; border-top: 1px solid #000; width: 22%; margin: 0.4em 0 0.6em 0; }
.front-package { margin-bottom: 0.9em; }
.hero-package { width: 100%; }
.lead p, .hero-package p { margin: 0 0 0.2em 0; text-indent: 1.2em; }
.lead .kicker, .lead .deck, .lead .byline, .lead .jump, .lead .opener, .hero-package .kicker, .hero-package .deck, .hero-package .byline, .hero-package .jump, .hero-package .opener { text-indent: 0; }
.opener:first-letter { font-size: 3.1em; float: left; line-height: 0.85; padding-right: 0.08em; font-weight: bold; }
.jump { font-size: 0.78em; font-style: italic; text-align: right; margin: 0.25em 0 0 0; }
.clear { clear: both; }
.strip-title { text-transform: uppercase; letter-spacing: 0.18em; font-size: 0.68em; font-weight: bold; margin: 0 0 0.45em 0; }
.section-ledger { margin: 0.7em 0 0.9em 0; }
.section-ledger-line { margin: 0.22em 0; font-size: 0.84em; text-align: left; }
.ledger-name { text-transform: uppercase; letter-spacing: 0.12em; font-weight: bold; }
.ledger-count { float: none; font-style: italic; margin-left: 0.5em; }
.headline-index { border-top: 3px double #000; border-bottom: 1px solid #000; padding: 0.45em 0 0.2em; margin: 0.9em 0; }
.headline-index-line { margin: 0.35em 0; font-size: 0.9em; text-align: left; }
.inside-section { text-transform: uppercase; font-size: 0.8em; font-weight: bold; letter-spacing: 0.1em; }
.folio-foot { border-top: 1px solid #000; font-size: 0.66em; letter-spacing: 0.2em; text-transform: uppercase; text-align: center; padding-top: 0.35em; margin-top: 1.2em; }
.folio-line { border-bottom: 1px solid #000; font-size: 0.64em; letter-spacing: 0.18em; text-transform: uppercase; text-align: center; padding-bottom: 0.3em; margin: 0 0 0.8em 0; }
.section-nav, .article-folio { font-size: 0.68em; letter-spacing: 0.12em; text-transform: uppercase; margin: -0.35em 0 0.8em; text-align: center; }
.section-title { text-align: center; font-size: 1.7em; font-variant: small-caps; letter-spacing: 0.08em; border-top: 3px double #000; border-bottom: 1px solid #000; padding: 0.18em 0; margin: 0 0 0.7em 0; }
.section-summary { text-align: center; font-size: 0.92em; font-style: italic; margin: -0.1em 0 0.8em 0; }
.section-list { margin-bottom: 0.8em; }
.section-story { margin-bottom: 0.85em; padding-bottom: 0.7em; border-bottom: 1px solid #d2d2d2; }
.section-lead-headline { font-size: 1.85em; line-height: 1.05; margin: 0.1em 0 0.2em 0; font-weight: bold; text-align: left; }
.section-lead-headline a { text-decoration: none; color: inherit; }
.section-lead-text { font-size: 0.94em; line-height: 1.34; margin: 0; }
.headline { font-size: 1.9em; line-height: 1.08; margin: 0.15em 0; font-weight: bold; text-align: left; }
.article-body p { margin: 0 0 0.2em 0; text-indent: 1.3em; }
.article-body > p:first-of-type { text-indent: 0; }
.article-body > p:first-of-type:first-letter { font-size: 3.1em; float: left; line-height: 0.85; padding-right: 0.08em; font-weight: bold; }
.end-mark { text-align: right; font-size: 0.8em; margin: 0.5em 0 0 0; }
''';
  }

  String _classicMasthead(PreparedEdition edition) {
    final roman = _romanYearVolume(edition.editionNumber);
    final sectionWord = edition.sectionCount == 1 ? 'section' : 'sections';
    final storyWord = edition.articleCount == 1 ? 'story' : 'stories';
    // Guest previews historically arrived as "Your Preview". That is an
    // internal placeholder, not a useful newspaper name for a reader.
    final paperName = edition.paperName.trim().toLowerCase() == 'your preview'
        ? 'Your Paper'
        : edition.paperName;
    return '''
<div class="masthead">
  <p class="ear-line">${_esc(edition.dateLine)}</p>
  <h1 class="paper-name">${_esc(paperName)}</h1>
  <p class="paper-promise">The news you choose, made for reading</p>
  <p class="vol-line">Vol. $roman · No. ${edition.editionNumber} · ${edition.articleCount} $storyWord in ${edition.sectionCount} $sectionWord</p>
</div>
''';
  }

  String _frontLedger(PreparedEdition edition) => '''
<div class="front-ledger">
  <span class="ledger-left">Lead story</span> · <span class="ledger-right">Read the full edition in the contents</span>
</div>
''';

  String _romanYearVolume(int editionNumber) {
    final volume = (editionNumber / 100).floor() + 1;
    const numerals = [
      'I',
      'II',
      'III',
      'IV',
      'V',
      'VI',
      'VII',
      'VIII',
      'IX',
      'X',
    ];
    return volume <= numerals.length ? numerals[volume - 1] : '$volume';
  }
}
