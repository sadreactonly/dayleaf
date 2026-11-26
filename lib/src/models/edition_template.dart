/// Visual template for generated editions.
enum EditionTemplate {
  /// Traditional newsprint: blackletter masthead, volume line, justified
  /// text, indented paragraphs, drop caps.
  classicNewspaper('Classic Newspaper'),

  /// Clean, readability-first digest styling.
  minimalDigest('Minimal Digest'),

  /// Visual, cover-led layout with more section identity.
  magazine('Magazine'),

  /// Compact, summary-forward layout optimized for speed.
  briefing('Briefing');

  final String label;

  const EditionTemplate(this.label);

  static EditionTemplate fromName(String? name) =>
      values.firstWhere((t) => t.name == name, orElse: () => classicNewspaper);
}
