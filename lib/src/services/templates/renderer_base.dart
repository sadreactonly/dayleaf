part of '../edition_template_renderers.dart';

abstract class EditionTemplateRenderer {
  const EditionTemplateRenderer();

  bool get usesMastheadFont => false;

  String buildStylesCss({required bool hasMastheadFont});

  String buildFrontPage(PreparedEdition edition);

  String buildContentsPage(PreparedEdition edition) =>
      _buildContentsPage(edition);

  String buildSectionPage(PreparedEdition edition, PreparedSection section);

  String buildArticlePage(PreparedEdition edition, PreparedArticle article);
}

String _frontIntroduction(PreparedEdition edition) =>
    edition.introduction == null || edition.introduction!.trim().isEmpty
    ? ''
    : '<div class="editor-introduction"><p class="editor-label">Editor&apos;s introduction · AI-assisted</p><p>${_esc(edition.introduction!)}</p></div>';

EditionTemplateRenderer createTemplateRenderer(EditionTemplate template) {
  switch (template) {
    case EditionTemplate.classicNewspaper:
      return const ClassicNewspaperRenderer();
    case EditionTemplate.minimalDigest:
      return const MinimalDigestRenderer();
    case EditionTemplate.magazine:
      return const MagazineRenderer();
    case EditionTemplate.briefing:
      return const BriefingRenderer();
  }
}
