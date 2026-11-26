part of '../edition_template_renderers.dart';

class MagazineRenderer extends EditionTemplateRenderer {
  const MagazineRenderer();

  @override
  String buildFrontPage(PreparedEdition edition) {
    final articles = edition.articles;
    if (articles.isEmpty) return '';
    final hero = articles.first;
    final featured = articles.skip(1).take(3);
    final sectionStrap = edition.sections
        .where((section) => section.articles.isNotEmpty)
        .take(3)
        .map((section) => section.title.toUpperCase())
        .join(' / ');

    final buffer = StringBuffer()
      ..write(_magazineMasthead(edition, sectionStrap))
      ..write(_frontIntroduction(edition))
      ..write('<div class="cover-story">');
    if (hero.topImagePath != null) {
      buffer.write(
        '<div class="figure cover-figure"><img class="cover-image" src="${hero.topImagePath}" alt=""/></div>',
      );
    }
    buffer.write('''
<p class="eyebrow">${_esc(hero.section)}</p>
<h2 class="cover-headline"><a href="${hero.href()}">${_esc(hero.title)}</a></h2>
<p class="cover-deck">${_esc(hero.deck(320))}</p>
<p class="byline">${_esc(hero.byline())}</p>
</div>
''');

    if (featured.isNotEmpty) {
      buffer.write(
        '<div class="feature-grid"><p class="feature-label">Elsewhere in this issue</p>',
      );
      for (final article in featured) {
        buffer.write('''
<div class="feature-card">
  <p class="eyebrow">${_esc(article.section)}</p>
  <h3 class="feature-headline"><a href="${article.href()}">${_esc(article.title)}</a></h3>
  <p class="feature-text">${_esc(article.bodyExcerpt(160))}</p>
  <p class="byline">${_esc(article.byline())}</p>
</div>
''');
      }
      buffer.write('</div>');
    }

    buffer.write(
      '<div class="sections-strip"><h3 class="sections-title">In this issue</h3>',
    );
    for (final section in edition.sections) {
      buffer.write(
        '<p class="sections-line"><a href="${_sectionHref(edition, section)}"><span>${_esc(section.title)}</span></a> · <span>${section.articles.length} stories</span></p>',
      );
    }
    buffer.write('</div>');
    return buffer.toString();
  }

  @override
  String buildSectionPage(PreparedEdition edition, PreparedSection section) {
    final lead = section.articles.isEmpty ? null : section.articles.first;
    final buffer = StringBuffer()
      ..write('<div class="section-opener">')
      ..write(
        '<p class="section-running"><a href="front.xhtml">${_esc(edition.paperName)}</a> · Issue ${edition.editionNumber} · ${_esc(edition.dateLine)}</p>',
      )
      ..write(
        '<p class="eyebrow">Section ${edition.sections.indexOf(section) + 1}</p>',
      )
      ..write('<h1 class="section-title">${_esc(section.title)}</h1>')
      ..write('<p class="section-summary">${_esc(section.summary)}</p>')
      ..write('</div>');

    if (lead != null) {
      buffer.write('''
<div class="section-feature">
${lead.topImagePath == null ? '' : '<div class="figure cover-figure"><img class="cover-image" src="${lead.topImagePath}" alt=""/></div>'}
  <h2 class="feature-headline"><a href="${lead.href()}">${_esc(lead.title)}</a></h2>
  <p class="feature-text">${_esc(lead.bodyExcerpt(220))}</p>
</div>
''');
    }

    for (final article in section.articles.skip(1)) {
      buffer.write('''
<div class="story-row">
  <h3 class="story-headline"><a href="${article.href()}">${_esc(article.title)}</a></h3>
  <p class="story-text">${_esc(article.deck(160))}</p>
</div>
''');
    }
    return buffer.toString();
  }

  @override
  String buildArticlePage(PreparedEdition edition, PreparedArticle article) {
    final sourceLink = article.link == null
        ? ''
        : '<p class="source-link"><a href="${_esc(article.link!)}">Read the original article</a></p>';
    final topFigure = article.topImagePath == null
        ? ''
        : '<div class="figure cover-figure"><img class="cover-image" src="${article.topImagePath}" alt=""/></div>';
    final deck = article.deckIfFresh(220);
    return '''
<p class="article-folio"><a href="front.xhtml">Front page</a> · <a href="${_sectionHref(edition, edition.sections.firstWhere((s) => s.title == article.section, orElse: () => edition.sections.first))}">${_esc(article.section)}</a></p>
<p class="eyebrow">${_esc(article.section)}</p>
<h1 class="headline">${_esc(article.title)}</h1>
${article.aiEdited ? '<p class="ai-notice">AI-assisted edit</p>' : ''}
<p class="byline">${_esc(article.byline())}</p>
${deck.isEmpty ? '' : '<p class="cover-deck">${_esc(deck)}</p>'}
$topFigure
<div class="article-body">${article.bodyXhtml}</div>
$sourceLink
''';
  }

  @override
  String buildStylesCss({required bool hasMastheadFont}) =>
      '''
${_sharedCss()}
body { font-family: serif; line-height: 1.58; margin: 0.9em; }
.masthead { text-align: center; margin-bottom: 1.2em; border-bottom: 1px solid #000; padding-bottom: 0.65em; }
.paper-name { font-size: 2.2em; margin: 0; letter-spacing: 0.02em; }
.date-line { margin: 0.25em 0 0 0; font-size: 0.82em; letter-spacing: 0.18em; text-transform: uppercase; }
.cover-strap { margin: 0 0 0.55em; font-size: 0.66em; letter-spacing: 0.22em; text-transform: uppercase; }
.eyebrow { text-transform: uppercase; letter-spacing: 0.18em; font-size: 0.72em; margin: 0 0 0.25em 0; }
.cover-headline, .headline { font-size: 1.95em; line-height: 1.12; margin: 0.05em 0 0.2em 0; }
.cover-deck { font-size: 1.08em; line-height: 1.45; margin: 0.1em 0 0.5em 0; }
.cover-story { margin-bottom: 1.4em; }
.cover-figure { margin: 0.9em 0 1em 0; }
.feature-grid { margin-top: 1.1em; border-top: 1px solid #000; }
.feature-label { margin: 0.55em 0 0; font-size: 0.68em; letter-spacing: 0.16em; text-transform: uppercase; }
.feature-card { display: inline-block; width: 30%; vertical-align: top; margin: 0 2% 0.8em 0; padding: 0.75em 0 0; }
.feature-card:last-child { margin-right: 0; }
.feature-headline, .story-headline { font-size: 1.2em; line-height: 1.2; margin: 0 0 0.15em 0; }
.feature-text, .story-text, .section-summary { margin: 0; }
.sections-strip { margin-top: 1.4em; padding-top: 0.7em; border-top: 3px double #000; }
.sections-title { margin: 0 0 0.5em 0; font-size: 0.8em; text-transform: uppercase; letter-spacing: 0.14em; }
.sections-line { margin: 0.3em 0; }
.sections-line span:last-child { float: right; font-style: italic; }
.section-opener { border-bottom: 1px solid #000; padding-bottom: 0.7em; margin-bottom: 1em; }
.section-running { font-size: 0.68em; letter-spacing: 0.14em; text-transform: uppercase; margin: 0 0 0.8em; }
.section-title { font-size: 1.7em; margin: 0.05em 0 0.15em 0; }
.section-feature { margin-bottom: 1.1em; }
.story-row { margin-bottom: 0.95em; padding-bottom: 0.8em; border-bottom: 1px solid #d4d4d4; }
.editor-introduction { border-top: 1px solid currentColor; border-bottom: 1px solid currentColor; margin: 0.8em 0; padding: 0.45em 0; }
.editor-label { font-size: 0.72em; text-transform: uppercase; letter-spacing: 0.08em; margin: 0 0 0.25em; }
.editor-introduction p:last-child { margin: 0; }
.byline { font-size: 0.84em; font-style: italic; margin: 0.1em 0 0.55em 0; }
.article-body p { margin: 0 0 0.75em 0; }
@media screen and (max-width: 480px) { .feature-card { display: block; width: auto; margin-right: 0; border-top: 1px solid #000; } }
''';

  String _magazineMasthead(PreparedEdition edition, String sectionStrap) =>
      '''
<div class="masthead">
  ${sectionStrap.isEmpty ? '' : '<p class="cover-strap">${_esc(sectionStrap)}</p>'}
  <h1 class="paper-name">${_esc(edition.paperName)}</h1>
  <p class="date-line">${_esc(edition.dateLine)} · Issue ${edition.editionNumber}</p>
</div>
''';
}
