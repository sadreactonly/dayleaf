part of '../../dayleaf.dart';

/// Input shared by the library and the version-1 command-line protocol.
///
/// Supply [articles], [sections], or [sources], in that precedence order.
/// Paths are resolved against the process working directory, not the manifest
/// file. Applications accepting remote jobs must choose safe paths themselves.
class EditionManifest {
  final String jobId;
  final DateTime date;
  final EditionTemplate template;
  final String paperName;
  final int editionNumber;
  final List<EditionSource> sources;

  /// Flat article payload for command-line and library callers.
  final List<Article>? articles;

  /// Legacy grouped payload accepted for local callers and older manifests.
  final Map<String, List<Article>>? sections;

  /// Destination EPUB path. Rendering creates parent directories and overwrites
  /// an existing file. Required by [EditionEngine.render].
  final String? outputPath;

  /// Optional local font file, embedded only by layouts that use a masthead.
  final String? fontPath;

  /// Optional introduction supplied by the caller; no text is AI-generated.
  final String? introduction;

  /// Optional editorial controls. Omitted means the legacy unlimited behavior.
  final EditionCuration curation;

  const EditionManifest({
    required this.jobId,
    required this.date,
    required this.template,
    required this.paperName,
    required this.editionNumber,
    this.sources = const [],
    this.articles,
    this.sections,
    this.outputPath,
    this.fontPath,
    this.introduction,
    this.curation = const EditionCuration(),
  });

  /// Decodes payload fields with defaults for omitted metadata.
  ///
  /// This factory does not validate the protocol envelope. The CLI checks
  /// `version` and `jobId` in [runManifestCommand] before calling it.
  factory EditionManifest.fromJson(Map<String, dynamic> json) {
    final rawSources = json['sources'];
    final rawArticles = json['articles'];
    final articles = rawArticles is List
        ? rawArticles
              .whereType<Map>()
              .map(
                (value) =>
                    _articleFromJson(Map<String, dynamic>.from(value), 'News'),
              )
              .toList(growable: false)
        : null;
    final rawSections = json['sections'];
    final sections = rawArticles is Map
        ? _sectionsFromJson(Map<String, dynamic>.from(rawArticles))
        : rawSections is Map
        ? _sectionsFromJson(Map<String, dynamic>.from(rawSections))
        : null;
    return EditionManifest(
      jobId: (json['jobId'] as String?)?.trim().isNotEmpty == true
          ? json['jobId'] as String
          : 'local-${DateTime.now().microsecondsSinceEpoch}',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      template: EditionTemplate.fromName(json['template'] as String?),
      paperName: (json['paperName'] as String?)?.trim().isNotEmpty == true
          ? json['paperName'] as String
          : 'Your Paper',
      editionNumber: (json['editionNumber'] as num?)?.toInt() ?? 1,
      sources: rawSources is List
          ? rawSources
                .whereType<Map>()
                .map(
                  (s) => EditionSource.fromJson(Map<String, dynamic>.from(s)),
                )
                .where((s) => s.enabled && s.url.isNotEmpty)
                .toList(growable: false)
          : const [],
      articles: articles,
      sections: sections,
      outputPath: json['outputPath'] as String?,
      fontPath: json['fontPath'] as String?,
      introduction: json['introduction'] as String?,
      curation: EditionCuration.fromJson(
        json['curation'] is Map
            ? Map<String, dynamic>.from(json['curation'] as Map)
            : const <String, dynamic>{},
      ),
    );
  }
}

/// Bounded, source-aware editorial selection applied after feed enrichment.
/// Zero values mean unlimited, which keeps older manifests unchanged.
///
/// Selection runs during preparation. Direct rendering of supplied articles
/// leaves their selection untouched; call [EditionEngine.prepare] first to
/// apply these controls. The first article may exceed [maxWords], so that
/// setting is a reading-budget target rather than a strict output-size limit.
class EditionCuration {
  final int maxArticles;
  final int maxWords;
  final int maxAgeHours;
  final int maxPerSource;
  final bool deduplicate;

  const EditionCuration({
    this.maxArticles = 0,
    this.maxWords = 0,
    this.maxAgeHours = 0,
    this.maxPerSource = 0,
    this.deduplicate = false,
  });

  factory EditionCuration.fromJson(Map<String, dynamic> json) =>
      EditionCuration(
        maxArticles: _positiveInt(json['maxArticles']),
        maxWords: _positiveInt(json['maxWords']),
        maxAgeHours: _positiveInt(json['maxAgeHours']),
        maxPerSource: _positiveInt(json['maxPerSource']),
        deduplicate: json['deduplicate'] as bool? ?? false,
      );

  static int _positiveInt(Object? value) {
    final parsed = value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    return parsed > 0 ? parsed : 0;
  }
}

class EditionSource {
  final String id;
  final String url;
  final String title;
  final String section;
  final bool enabled;

  const EditionSource({
    required this.id,
    required this.url,
    required this.title,
    required this.section,
    this.enabled = true,
  });

  factory EditionSource.fromJson(Map<String, dynamic> json) => EditionSource(
    id: json['id'] as String? ?? '',
    url: json['url'] as String? ?? '',
    title: json['title'] as String? ?? 'Unknown source',
    section: json['section'] as String? ?? 'News',
    enabled: json['enabled'] as bool? ?? true,
  );
}
