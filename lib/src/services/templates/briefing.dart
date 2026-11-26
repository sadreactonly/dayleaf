part of '../edition_template_renderers.dart';

class BriefingRenderer extends EditionTemplateRenderer {
  const BriefingRenderer();

  @override
  String buildFrontPage(PreparedEdition edition) {
    final articles = edition.articles;
    if (articles.isEmpty) return '';
    final lead = articles.first;
    final watchNext = articles.length > 1 ? articles[1] : lead;
    final whyItMatters = edition.sections
        .map((section) => section.summary.trim())
        .firstWhere(
          (summary) => summary.isNotEmpty,
          orElse: () => lead.bodyExcerpt(180),
        );
    final buffer = StringBuffer()
      ..write(_briefingMasthead(edition))
      ..write(_frontIntroduction(edition))
      ..write(
        '<div class="brief-box briefing-block"><p class="brief-label">What happened</p><p class="brief-copy">${_esc(lead.deck(220))}</p></div>',
      )
      ..write(
        '<div class="briefing-block"><p class="brief-label">Why it matters</p><p class="brief-copy">${_esc(whyItMatters)}</p></div>',
      )
      ..write(
        '<div class="briefing-block"><p class="brief-label">Watch next</p><p class="brief-copy"><a href="${watchNext.href()}">${_esc(watchNext.title)}</a></p></div>',
      )
      ..write(
        '<div class="briefing-numbers"><p class="brief-label">In numbers</p><p><span><strong>${edition.articleCount}</strong> stories</span><span><strong>${edition.sectionCount}</strong> sections</span><span><strong>${edition.editionNumber}</strong> issue</span></p></div>',
      )
      ..write(
        '<div class="story-index"><h3 class="list-title">Story index</h3>',
      );

    for (var i = 0; i < articles.length; i++) {
      final article = articles[i];
      buffer.write('''
<div class="story-index-item">
  <span class="story-number">${i + 1}.</span>
  <p class="story-kicker">${_esc(article.section)}</p>
  <h4 class="story-headline"><a href="${article.href()}">${_esc(article.title)}</a></h4>
  <p class="story-text">${_esc(article.bodyExcerpt(140))}</p>
</div>
''');
    }
    buffer.write('</div>');

    if (edition.sections.isNotEmpty) {
      buffer.write(
        '<div class="section-briefs"><h3 class="list-title">Section briefs</h3>',
      );
      for (final section in edition.sections) {
        buffer.write(
          '<p class="brief-line"><a href="${_sectionHref(edition, section)}"><span class="brief-section">${_esc(section.title)}</span></a> ${_esc(section.summary)}</p>',
        );
      }
      buffer.write('</div>');
    }

    return buffer.toString();
  }

  @override
  String buildSectionPage(PreparedEdition edition, PreparedSection section) {
    final buffer = StringBuffer()
      ..write(
        '<p class="section-nav"><a href="front.xhtml">Front page</a> · Section ${edition.sections.indexOf(section) + 1}</p>',
      )
      ..write('<h1 class="section-title">${_esc(section.title)}</h1>')
      ..write('<p class="brief-copy">${_esc(section.summary)}</p>')
      ..write('<div class="section-bullets">');
    for (final article in section.articles) {
      buffer.write('''
<div class="bullet-row">
  <h3 class="story-headline"><a href="${article.href()}">${_esc(article.title)}</a></h3>
  <p class="story-text">${_esc(article.deck(120))}</p>
</div>
''');
    }
    buffer.write('</div>');
    return buffer.toString();
  }

  @override
  String buildArticlePage(PreparedEdition edition, PreparedArticle article) {
    final sourceLink = article.link == null
        ? ''
        : '<p class="source-link"><a href="${_esc(article.link!)}">Read the original article</a></p>';
    final topFigure = article.topImagePath == null
        ? ''
        : '<div class="figure"><img src="${article.topImagePath}" alt=""/></div>';
    return '''
<p class="article-folio"><a href="front.xhtml">Front page</a> · <a href="${_sectionHref(edition, edition.sections.firstWhere((s) => s.title == article.section, orElse: () => edition.sections.first))}">${_esc(article.section)}</a></p>
<p class="story-kicker">${_esc(article.section)} · ${_esc(article.sourceTitle)}</p>
<h1 class="headline">${_esc(article.title)}</h1>
${article.aiEdited ? '<p class="ai-notice">AI-assisted edit</p>' : ''}
<p class="brief-copy">${_esc(article.deckIfFresh(180).isEmpty ? article.bodyExcerpt(180) : article.deckIfFresh(180))}</p>
$topFigure
<div class="article-body">${article.bodyXhtml}</div>
$sourceLink
''';
  }

  @override
  String buildStylesCss({required bool hasMastheadFont}) =>
      '''
${_sharedCss()}
body { font-family: serif; line-height: 1.5; margin: 0.85em; }
.masthead { margin-bottom: 1em; padding-bottom: 0.6em; border-bottom: 2px solid #000; }
.paper-name { font-size: 1.8em; margin: 0; }
.date-line { margin: 0.2em 0 0 0; font-size: 0.82em; text-transform: uppercase; letter-spacing: 0.16em; }
.brief-box { border-top: 1px solid #000; }
.briefing-block { border-bottom: 1px solid #000; padding: 0.55em 0; }
.briefing-numbers { border-bottom: 2px solid #000; padding: 0.55em 0; margin-bottom: 1em; }
.briefing-numbers p:last-child { margin: 0.35em 0 0; }
.briefing-numbers span { display: inline-block; width: 31%; font-size: 0.78em; text-transform: uppercase; letter-spacing: 0.08em; }
.briefing-numbers strong { display: block; font-size: 1.65em; font-weight: normal; letter-spacing: 0; }
.brief-label, .list-title, .story-kicker, .brief-section { text-transform: uppercase; letter-spacing: 0.14em; font-size: 0.74em; }
.brief-copy { margin: 0.25em 0 0 0; font-size: 0.96em; }
.story-index, .section-briefs { margin-top: 1em; }
.list-title { border-bottom: 1px solid #000; padding-bottom: 0.2em; margin: 0 0 0.7em 0; }
.story-index-item, .bullet-row { margin-bottom: 0.85em; padding-bottom: 0.7em; border-bottom: 1px solid #d8d8d8; }
.story-number { float: left; width: 1.4em; font-weight: bold; font-size: 1.1em; }
.story-index-item .story-kicker, .story-index-item .story-headline, .story-index-item .story-text { margin-left: 1.7em; }
.story-headline, .headline { font-size: 1.28em; line-height: 1.2; margin: 0.08em 0 0.15em 0; }
.story-text { margin: 0; font-size: 0.93em; }
.brief-line { margin: 0.45em 0; }
.brief-section { font-weight: bold; margin-right: 0.4em; }
.section-title { font-size: 1.45em; margin: 0 0 0.25em 0; }
.article-body p { margin: 0 0 0.7em 0; }
''';

  String _briefingMasthead(PreparedEdition edition) =>
      '''
<div class="masthead">
  <h1 class="paper-name">${_esc(edition.paperName)} Briefing</h1>
  <p class="date-line">${_esc(edition.dateLine)}</p>
</div>
''';
}
