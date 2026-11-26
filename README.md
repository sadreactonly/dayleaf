# Dayleaf

**Turn feeds and articles into a reading edition of your own.**

[![Dart checks](https://github.com/sadreactonly/dayleaf/actions/workflows/ci.yml/badge.svg)](https://github.com/sadreactonly/dayleaf/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Dayleaf is a pure Dart library and command-line tool for turning RSS/Atom feeds or prepared articles into styled EPUB editions.

Build a personal reading digest, add EPUB export to a Dart application, or run the CLI from your own scheduled job. Dayleaf handles the feed, article, image, curation, and EPUB pipeline without Flutter or a hosted account.

```text
RSS / Atom feeds ──→ Fetch and extract ──→ Select articles
                                              │
Supplied HTML articles ────────────────────────┤
                                              ↓
                             Clean markup and process images
                                              ↓
                             Apply layout and write an EPUB
```

## Features

- RSS 2.0 and Atom parsing
- Best-effort full-text extraction from article links
- Lead and inline image processing
- Optional article limits, age filters, source balancing, word limits, and title deduplication
- EPUB metadata, table of contents, sanitised HTML, and four built-in layouts
- A JSON CLI and a Dart API with injectable network services
- SSRF-aware public-URL checks and response-size limits

| Template | Character |
| --- | --- |
| `classicNewspaper` | Traditional newspaper styling with masthead and drop caps |
| `minimalDigest` | Compact, readability-first digest |
| `magazine` | Cover-led layout with stronger section identity |
| `briefing` | Compact, summary-forward layout |

## Quickstart

Requires **Dart 3.10 or newer (below 4.0)**. Flutter is not required. Download or clone this repository, then open its root directory in a terminal.

Dayleaf is distributed as source on GitHub, not through pub.dev. `publish_to: none` prevents accidental package publication. `dart pub get` installs the project's dependencies; it does not install Dayleaf from pub.dev.

```sh
git clone https://github.com/sadreactonly/dayleaf.git
cd dayleaf
dart pub get
dart run bin/dayleaf.dart render example/articles.json
```

The offline example writes `example.epub` and requires no feed, account, API key, or network access. The library example writes `library-example.epub`:

```sh
dart run example/library.dart
```

`example/feeds.json` shows the feed shape, but its URL is an explicit placeholder. Replace it with a feed you are allowed to fetch before using it.

To try a different layout, change `template` in `example/articles.json` to one of the four values above and run the same command. Open the resulting `.epub` with your preferred EPUB reader.

Run the verification suite:

```sh
dart format --output=none --set-exit-if-changed lib bin test example
dart analyze --fatal-infos
dart test
```

You can also build a local executable:

```sh
mkdir -p build
dart compile exe bin/dayleaf.dart -o build/dayleaf
./build/dayleaf render example/articles.json
```

## CLI

```sh
dart run bin/dayleaf.dart prepare manifest.json
dart run bin/dayleaf.dart render manifest.json
```

`prepare` fetches and enriches sources, applies curation, and prints normalised JSON. `render` writes an EPUB and prints its output path and article count. Errors and diagnostics go to stderr; a failed individual feed is also listed in `failedFeeds` in a successful `prepare` result.

See [docs/manifest.md](docs/manifest.md) for the complete protocol.

## Library integration

Dayleaf can be consumed directly from GitHub without a pub.dev release:

```yaml
dependencies:
  dayleaf:
    git:
      url: https://github.com/sadreactonly/dayleaf.git
      ref: main
```

For reproducible integrations, replace `main` with the full commit SHA you have tested. For local development, clone this repository beside your consuming project and use a path dependency:

```yaml
dependencies:
  dayleaf:
    path: ../dayleaf
```

Then import `package:dayleaf/dayleaf.dart`:

```dart
import 'package:dayleaf/dayleaf.dart';

final result = await EditionEngine().render(
  EditionManifest(
    jobId: 'morning-001',
    date: DateTime.now(),
    template: EditionTemplate.minimalDigest,
    paperName: 'My Paper',
    editionNumber: 1,
    outputPath: 'output.epub',
    articles: const [
      Article(
        title: 'A story',
        sourceTitle: 'My notes',
        section: 'News',
        contentHtml: '<p>Hello, EPUB.</p>',
      ),
    ],
  ),
);
print(result['outputPath']);
```

## Limitations

Extraction and feed parsing are best effort. `prepare` returns partial failures in `failedFeeds` and logs the underlying error to stderr. When content is supplied directly, `render` uses that content; it does not run `prepare` or apply curation again. Curation's word limit is a soft cap: the first article is always allowed, and subsequent articles that exceed the remaining budget are skipped. Deduplication uses an ASCII-oriented title key: titles consisting entirely of non-Latin characters can be dropped when this option is enabled. Leave deduplication off for those feeds.

`prepare` returns article and section data but intentionally drops render-only fields such as `outputPath`, `fontPath`, and `introduction`. A two-step caller must add those fields before calling `render`. Local `outputPath` and `fontPath` values are trusted by the host process; validate or sandbox them when manifests are untrusted.

The engine does not schedule jobs, deliver to Kindle, store data, manage accounts, verify copyright, or make a security guarantee for generated editions. Review source rights and generated output before redistribution.

The current output is EPUB 2 with English metadata and interface text. RSS date offsets are not fully supported, and extraction does not execute JavaScript or bypass paywalls. Tests check archive structure, XML, navigation, and sanitisation; they are not EPUBCheck certification or a guarantee of identical rendering on every reader.

## Documentation

- [Manifest reference](docs/manifest.md): inputs, defaults, curation, and CLI results.
- [Architecture](docs/architecture.md): source map for the protocol, engine, EPUB preparation, sanitisation, and individual template renderers.
- [Contributing](CONTRIBUTING.md): local checks and test expectations.
- [Security](SECURITY.md): URL handling and safe host integration.
- [Changelog](CHANGELOG.md): standalone changes.

The MIT license covers this repository's code and original examples. Fetched articles, images, fonts, and third-party dependencies retain their own terms.

## Contributing

Bug reports and focused improvements are welcome. Include a minimal manifest, the Dart version, and the expected result when opening an issue. Use original sample content and remove private URLs and credentials. See [CONTRIBUTING.md](CONTRIBUTING.md) for the checks to run before a pull request, and [SECURITY.md](SECURITY.md) for vulnerability reporting.

## Project background

Dayleaf was extracted from a Flutter reading application to make its feed-to-EPUB pipeline reusable. It is maintained as a standalone project; the original application is not required to run it.

## License

Dayleaf is released under the MIT License; see [LICENSE](LICENSE).
