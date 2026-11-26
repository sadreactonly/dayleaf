part of '../edition_template_renderers.dart';

String _sharedCss() => '''
img { max-width: 100%; }
.figure { margin: 0.8em 0; text-align: center; }
.caption { font-size: 0.8em; font-style: italic; text-align: center; margin-top: 0.2em; }
a { text-decoration: none; color: inherit; }
.contents-kicker { margin: 0 0 0.6em; font-size: 0.72em; letter-spacing: 0.16em; text-transform: uppercase; }
.contents-title { margin: 0 0 0.45em; font-size: 1.8em; line-height: 1.12; }
.contents-date { margin: 0 0 1.35em; font-size: 0.86em; font-style: italic; }
.contents-section { margin: 1.1em 0 0.3em; padding-bottom: 0.25em; border-bottom: 1px solid #000; font-size: 0.78em; letter-spacing: 0.13em; text-transform: uppercase; }
.contents-table { width: 100%; border-collapse: collapse; }
.contents-row { border-bottom: 1px dotted #777; }
.contents-story { padding: 0.42em 0.7em 0.42em 0; vertical-align: top; }
.contents-page { width: 2.2em; padding: 0.42em 0; text-align: right; font-weight: bold; vertical-align: top; }
.contents-note { margin-top: 1.6em; font-size: 0.76em; font-style: italic; }
.section-nav, .article-folio { font-size: 0.72em; letter-spacing: 0.12em; text-transform: uppercase; margin: 0 0 0.8em; }
.source-link { font-size: 0.85em; margin-top: 1.2em; }
blockquote { margin-left: 0; padding-left: 1em; font-style: italic; border-left: 2px solid #000; }
''';

String _buildContentsPage(PreparedEdition edition) {
  final buffer = StringBuffer()
    ..write(
      '<p class="contents-kicker">${_esc(edition.paperName)} · Issue ${edition.editionNumber}</p>',
    )
    ..write('<h1 class="contents-title">What&apos;s in this issue</h1>')
    ..write('<p class="contents-date">${_esc(edition.dateLine)}</p>');

  for (final section in edition.sections) {
    buffer.write(
      '<h2 class="contents-section"><a href="${_sectionHref(edition, section)}">${_esc(section.title)}</a></h2>',
    );
    buffer.write('<table class="contents-table">');
    for (final article in section.articles) {
      buffer.write(
        '<tr class="contents-row"><td class="contents-story"><a href="${article.href()}">${_esc(article.title)}</a></td><td class="contents-page"><a href="${article.href()}">${edition.pageForArticle(article)}</a></td></tr>',
      );
    }
    buffer.write('</table>');
  }
  buffer.write(
    '<p class="contents-note">Locations follow this edition&apos;s reading order.</p>',
  );
  return buffer.toString();
}

String _sectionHref(PreparedEdition edition, PreparedSection section) {
  final index = edition.sections.indexOf(section);
  return 'sec_${index < 0 ? 0 : index}.xhtml';
}

String _esc(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
