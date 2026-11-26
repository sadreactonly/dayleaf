# Contributing

Install the Dart SDK required by `pubspec.yaml`, then run:

```sh
dart pub get
dart format --output=none --set-exit-if-changed lib bin test example
dart analyze
dart test
```

Keep the public API documented and prefer deterministic tests with injected transports or local article data. Do not add credentials, private feeds, downloaded media, generated build directories, or personal paths to commits.

Changes to HTML sanitisation, URL handling, image processing, and EPUB structure should include focused regression tests. If behavior changes, update the manifest documentation and changelog. Changes should remain independent of Flutter and product-specific delivery code.
