part of '../edition_template_renderers.dart';

class MinimalDigestRenderer extends EditionTemplateRenderer {
  const MinimalDigestRenderer();

  @override
  String buildFrontPage(PreparedEdition edition) {
    final articles = edition.articles;
    if (articles.isEmpty) return '';

    // The digest deliberately makes no story visually dominant. It is the
    // quick, typography-led option, so the first five stories receive the
    // same treatment and images stay inside the articles themselves.
    final digestStories = articles.take(5).toList(growable: false);
    final buffer = StringBuffer()
      ..write(_minimalMasthead(edition))
      ..write(_frontIntroduction(edition))
      ..write(
        '<div class="summary"><p class="summary-label">Today in ${digestStories.length}</p><p class="summary-text">${edition.articleCount} stories across ${edition.sectionCount} sections. Read the essential headlines first.</p></div>',
      )
      ..write(
        '<div class="story-stack"><h3 class="block-title">The essential stories</h3>',
      );
    for (var index = 0; index < digestStories.length; index++) {
      final article = digestStories[index];
      buffer.write('''
<div class="story-entry">
  <span class="story-number">${index + 1}</span>
  <p class="card-kicker">${_esc(article.section)}</p>
  <h4 class="story-headline"><a href="${article.href()}">${_esc(article.title)}</a></h4>
  <p class="story-excerpt">${_esc(article.bodyExcerpt(180))}</p>
</div>
''');
    }
    buffer.write('</div>');

    buffer.write('<div class="inside"><h3 class="block-title">Sections</h3>');
    for (final section in edition.sections) {
      buffer.write(
        '<p class="section-line"><a href="${_sectionHref(edition, section)}"><span class="section-name">${_esc(section.title)}</span></a> · <span class="section-count">${section.articles.length} stories</span></p>',
      );
    }
    buffer.write('</div>');

    return buffer.toString();
  }

  @override
  String buildSectionPage(PreparedEdition edition, PreparedSection section) {
    final buffer = StringBuffer()
      ..write('<p class="section-nav"><a href="front.xhtml">Front page</a></p>')
      ..write('<h1 class="section-title">${_esc(section.title)}</h1>')
      ..write('<p class="section-summary">${_esc(section.summary)}</p>');
    if (section.articles.isNotEmpty) {
      buffer.write('<div class="section-list">');
      for (final article in section.articles) {
        buffer.write('''
<div class="section-entry">
  <h3 class="story-headline"><a href="${article.href()}">${_esc(article.title)}</a></h3>
  <p class="story-excerpt">${_esc(article.bodyExcerpt(200))}</p>
</div>
''');
      }
      buffer.write('</div>');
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
        : '<div class="figure hero-figure"><img src="${article.topImagePath}" alt=""/></div>';

    return '''
<p class="article-folio"><a href="front.xhtml">Front page</a> · <a href="${_sectionHref(edition, edition.sections.firstWhere((s) => s.title == article.section, orElse: () => edition.sections.first))}">${_esc(article.section)}</a></p>
<p class="kicker">${_esc(article.section)} · ${_esc(article.sourceTitle)}</p>
<h1 class="headline">${_esc(article.title)}</h1>
${article.aiEdited ? '<p class="ai-notice">AI-assisted edit</p>' : ''}
<p class="byline">${_esc(article.byline())}</p>
$topFigure
<div class="article-body">${article.bodyXhtml}</div>
$sourceLink
''';
  }

  @override
  String buildStylesCss({required bool hasMastheadFont}) =>
      '''
${_sharedCss()}
body { font-family: serif; line-height: 1.62; margin: 1em; color: #111; }
.masthead { text-align: center; margin-bottom: 1.4em; padding-bottom: 0.8em; border-bottom: 1px solid #000; }
.paper-name { font-size: 1.9em; margin: 0; letter-spacing: 0.03em; }
.date-line { margin: 0.35em 0 0 0; font-size: 0.85em; text-transform: uppercase; letter-spacing: 0.14em; }
.summary { margin: 0 0 1.2em 0; padding: 0.5em 0; border-top: 1px solid #000; border-bottom: 1px solid #000; }
.summary-label, .block-title, .card-kicker, .kicker { text-transform: uppercase; letter-spacing: 0.14em; font-size: 0.76em; }
.summary-text, .section-summary { margin: 0.35em 0 0 0; font-size: 0.98em; }
.editor-introduction { border-top: 1px solid currentColor; border-bottom: 1px solid currentColor; margin: 0.8em 0; padding: 0.45em 0; }
.editor-label { font-size: 0.72em; text-transform: uppercase; letter-spacing: 0.08em; margin: 0 0 0.25em; }
.editor-introduction p:last-child { margin: 0; }
.byline { font-size: 0.85em; font-style: italic; margin: 0.1em 0 0.8em 0; }
.story-stack { margin-top: 1.4em; }
.block-title { border-bottom: 1px solid #000; padding-bottom: 0.25em; margin: 0 0 0.8em 0; }
.story-entry, .section-entry { margin-bottom: 1em; padding: 0 0 0.9em 2.35em; border-bottom: 1px solid #d4d4d4; position: relative; }
.story-entry .story-number { position: absolute; left: 0; top: 0.05em; font-size: 2.25em; line-height: 1; color: #666; font-weight: normal; }
.story-headline { font-family: sans-serif; font-size: 1.15em; line-height: 1.22; margin: 0 0 0.15em 0; }
.story-excerpt { margin: 0; font-family: sans-serif; font-size: 0.92em; line-height: 1.4; }
.inside { margin-top: 1.2em; }
.section-line { display: block; padding: 0.45em 0; border-bottom: 1px solid #d4d4d4; }
.section-name { font-weight: bold; }
.section-count { float: right; font-size: 0.85em; font-style: italic; }
.section-title { font-size: 1.55em; margin: 0 0 0.3em 0; }
.article-body p { margin: 0 0 0.8em 0; }
.hero-figure { margin: 1em 0; }
''';

  String _minimalMasthead(PreparedEdition edition) =>
      '''
<div class="masthead">
  <h1 class="paper-name">${_esc(edition.paperName)}</h1>
  <p class="date-line">${_esc(edition.dateLine)}</p>
</div>
''';
}
