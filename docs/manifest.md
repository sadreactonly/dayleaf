# Manifest protocol

The CLI accepts a JSON object with `version: 1` and a non-empty `jobId`.

## Top-level fields

| Field | Type | Default / behavior |
| --- | --- | --- |
| `version` | integer | Must be `1`. |
| `jobId` | string | Required by the CLI; echoed in results. |
| `date` | ISO-8601 string | Current time when omitted by the Dart parser. |
| `template` | string | `classicNewspaper`; also `minimalDigest`, `magazine`, `briefing`. |
| `paperName` | string | `Your Paper`. |
| `editionNumber` | integer | `1`. |
| `outputPath` | string | Required by `render`; destination EPUB path. |
| `fontPath` | string | Optional trusted local masthead font. |
| `introduction` | string | Optional edition introduction. |
| `articles` | array | Flat article input. |
| `sections` | object | Legacy grouped article input. |
| `sources` | array | Enabled RSS/Atom sources when articles/sections are absent. |
| `curation` | object | Optional selection controls. |

For useful output, supply `title`, `sourceTitle`, `section`, and `contentHtml` on each article. The JSON parser supplies defaults (`Untitled`, `Unknown source`, `News` or the enclosing section, and an empty body) if those fields are omitted. The typed Dart `Article` constructor requires all four fields.

| Optional article field | Meaning |
| --- | --- |
| `link` | Original article URL; used for extraction only when loading feeds. |
| `author` | Byline. |
| `publishedAt` | ISO-8601 date; missing or unparseable dates remain undated. |
| `deck` | Caller-supplied standfirst. Dayleaf does not call an AI service. |
| `leadImageUrl` | Image URL; rendering may fetch this and inline HTML images. |
| `aiEdited` | Defaults to `false`; when true, adds an AI-assisted edit label. |

A source contains `id`, `url`, `title`, `section`, and optional `enabled` (default `true`). Disabled sources and empty URLs are skipped. Feed loading takes up to ten entries per source before curation; the CLI does not expose a per-feed fetch-count override. `RssClient.fetchFeed` exposes `maxArticles` for library callers.

Content precedence is flat `articles`, then grouped content, then `sources`. An explicitly empty article list takes precedence over feeds. For compatibility, grouped content is also accepted as an object in `articles`; prefer `sections` for new grouped inputs. Unknown template names fall back to `classicNewspaper`. Invalid date strings use the current time. Unknown keys are ignored, but incorrectly typed values can throw.

## Curation

`curation` accepts positive `maxArticles`, `maxWords`, `maxAgeHours`, and `maxPerSource` values, plus boolean `deduplicate`. Zero or omitted numeric values mean unlimited. Selection runs during `prepare`, including preparation invoked by feed-only `render`. Direct rendering of supplied articles does not apply these controls.

- Articles are considered newest first. Missing dates sort as January 1, 2000.
- `maxAgeHours` is relative to the manifest's `date`; undated articles are kept.
- `maxPerSource` counts lowercased source titles, not source IDs.
- `maxWords` is a soft budget: the first article is allowed even if it exceeds the budget. Later over-budget articles are skipped, allowing shorter ones to fit. Article bodies are never truncated.
- `deduplicate` defaults to `false`. When enabled, it lowercases titles and strips non-ASCII letters and digits before comparing them. Empty normalised titles are dropped. Avoid this option for non-Latin feeds.

## Commands and results

`prepare` fetches sources, attempts extraction, sorts articles, applies curation, and prints `articles`, grouped `sections`, and `failedFeeds`. One failed source does not fail the whole preparation. `render` uses supplied articles/sections directly, or prepares sources when no content is supplied, then prints `outputPath`, `template`, and `articleCount`.

For a prepare-then-render workflow, add `outputPath`, `fontPath`, or `introduction` back to the prepare result before rendering; those render-only fields are not emitted by `prepare`.

Both commands print one JSON result to stdout. Errors and stack traces go to stderr and set a non-zero exit code. Output and font paths are local paths trusted by the host process; sandbox them when accepting untrusted manifests.

Paths are relative to the process working directory, not the manifest file. Rendering creates destination directories and overwrites an existing output file. The manifest size limit is 32 MiB. A font file is read locally when specified; no fonts are bundled.

`prepare` can succeed with an empty article list even if every feed fails. Feed-only `render` logs failures but does not include `failedFeeds` in its result. Use two steps when your application must decide whether partial or empty editions are acceptable. Extraction failures fall back to feed content; image failures omit the image.

Exit codes: `0` for a completed command (including partial feed failures), `64` for invalid command/argument count, and `1` for malformed input or an operation failure.

## Two-step example

```sh
dart run bin/dayleaf.dart prepare example/articles.json > prepared.json
```

Add `"outputPath": "prepared.epub"` at the top level of `prepared.json`, then run:

```sh
dart run bin/dayleaf.dart render prepared.json
```

The executable writes one JSON object per successful invocation. For example:

```json
{"version":1,"jobId":"offline-example","outputPath":"example.epub","template":"classicNewspaper","articleCount":2}
```
