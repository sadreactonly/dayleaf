# Changelog

## Unreleased

- Split protocol/engine, EPUB construction, and template rendering into responsibility-focused files while preserving public imports, API signatures, and behavior.
- Initial standalone extraction of the feed preparation and EPUB rendering engine.
- Added a Dart CLI with `prepare` and `render` commands.
- Added offline article and library examples, manifest documentation, architecture notes, contribution guidance, and security guidance.
- Named the standalone project Dayleaf and disabled pub.dev publication.
- Matched the EPUB package and navigation identifiers instead of using an app-specific navigation identifier.
- Added offline feed parsing, CLI process, and four-template EPUB structure regression tests, plus GitHub Actions checks.
