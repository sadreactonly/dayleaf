# Architecture

Dayleaf is a headless, Flutter-free pipeline:

1. `RssClient` parses RSS 2.0 and Atom documents.
2. `ArticleExtractor` attempts to replace short feed snippets with fuller HTML from article links.
3. `EditionEngine` groups, sorts, and curates articles, while reporting per-source failures.
4. `ImageFetcher` downloads and processes lead and inline images.
5. `EpubBuilder` sanitises article markup and writes the EPUB archive, metadata, table of contents, styles, and selected template.

The public entry point is `lib/dayleaf.dart`, which exports the models and services plus `EditionEngine`, `EditionManifest`, and `EditionCuration`. `bin/dayleaf.dart` is a thin JSON adapter over the same API. `example/` contains offline CLI and library examples; `test/` contains protocol, network-safety, curation, and EPUB tests.

## Source map

| Location | Responsibility |
| --- | --- |
| `lib/dayleaf.dart` | Public exports and the engine/protocol library boundary. |
| `lib/src/protocol/manifest.dart` | Manifest, source, and curation configuration models and input defaults. |
| `lib/src/protocol/json.dart` | Article JSON encoding and decoding, including grouped inputs. |
| `lib/src/protocol/cli.dart` | Manifest file limits, protocol validation, command dispatch, and JSON stdout. |
| `lib/src/engine/edition_engine.dart` | Feed enrichment, prepare/render orchestration, and result payloads. |
| `lib/src/engine/curation.dart` | Article selection, title deduplication, and count/age/word limits. |
| `lib/src/services/epub_builder.dart` | Public `EpubBuilder` API and ZIP archive assembly. |
| `lib/src/services/epub/edition_preparer.dart` | Article ordering, image selection/fetching, and prepared render models. |
| `lib/src/services/epub/html_sanitizer.dart` | Allowed elements, unsafe markup removal, and image placeholders. |
| `lib/src/services/epub/text_cleanup.dart` | Text extraction, paragraph splitting, and encoded-embed cleanup. |
| `lib/src/services/epub/documents.dart` | XHTML wrappers, OPF metadata/manifest/spine, and NCX navigation. |
| `lib/src/services/epub/markup.dart` | Shared XML escaping and image placeholder markup. |
| `lib/src/services/edition_template_renderers.dart` | Existing renderer library entry point. |
| `lib/src/services/templates/prepared_models.dart` | Prepared edition, section, and article models used by renderers. |
| `lib/src/services/templates/renderer_base.dart` | Renderer contract, template factory, and introduction markup. |
| `lib/src/services/templates/classic_newspaper.dart` | Classic Newspaper layout and styles. |
| `lib/src/services/templates/minimal_digest.dart` | Minimal Digest layout and styles. |
| `lib/src/services/templates/magazine.dart` | Magazine layout and styles. |
| `lib/src/services/templates/briefing.dart` | Briefing layout and styles. |
| `lib/src/services/templates/shared_markup.dart` | Shared CSS, contents-page markup, section links, and escaping. |

The extracted implementation files use Dart `part`/`part of` declarations. They
remain members of their original libraries, so private helpers stay private and
existing public types keep the same library identity. Import
`package:dayleaf/dayleaf.dart` as before; existing imports of
`src/services/epub_builder.dart` and `src/services/edition_template_renderers.dart`
also keep working. Do not import individual part files directly.

This organisation changes file ownership only. Template markup and CSS,
sanitisation rules, selection order, command-line payloads, and public
constructors and method signatures remain unchanged.

The engine has no UI, persistence, scheduler, delivery provider, account system, or Flutter dependency. A host can inject custom `RssClient`, `ArticleExtractor`, or `ImageFetcher` implementations for deterministic tests or a different transport policy.

The network layer rejects credentials, non-HTTP(S) URLs, and destinations resolving to private or special-use addresses, and applies response-size limits. These checks are defense in depth rather than a complete security boundary. Hosts should add timeouts, rate limits, egress controls, sandboxing, and a content policy appropriate to deployment.

This repository is a deliberate copy of the reusable package extracted from the original app. The original app continues to use its own in-tree package copy and is not changed by this repository.
