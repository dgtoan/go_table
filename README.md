<!--
This README describes the package. If you publish this package to pub.dev,
this README's contents appear on the landing page for your package.

For information about how to write a good package README, see the guide for
[writing package pages](https://dart.dev/tools/pub/writing-package-pages).

For general information about developing packages, see the Dart guide for
[creating packages](https://dart.dev/guides/libraries/create-packages)
and the Flutter guide for
[developing packages and plugins](https://flutter.dev/to/develop-packages).
-->

# Go Table

A flexible and customizable table widget for Flutter.

## Features

TODO: List what your package can do. Maybe include images, gifs, or videos.

## Installation

Add the package from GitHub to your `pubspec.yaml`:

```yaml
dependencies:
  go_table:
    git:
      url: https://github.com/dgtoan/go_table.git
      ref: v2.1.0
```

Then run:

```bash
flutter pub get
```

TODO: Put a short description of the package here that helps potential users
know whether this package might be useful for them.

## Development

Create a new version tag and push it to GitHub:

```bash
git add .
git commit -m "Release version 1.0.0"
git tag v1.0.0
git push origin main
git push origin v1.0.0
```


## Getting started

TODO: List prerequisites and provide or point to information on how to
start using the package.

## Usage

```dart
GoTable<Order>(
  data: orders,
  // Narrowest width of one flex unit: a `flex: n` column is at least
  // n × flexMinWidth wide (default 64).
  flexMinWidth: 120,
  columns: [
    GoTableColumn(headerLabel: 'STT', width: 48, pinned: true,
        cellBuilder: (i, _) => Text('${i + 1}')),
    GoTableColumn(headerLabel: 'Code', width: 120, pinned: true,
        cellBuilder: (_, o) => Text(o.code)),
    GoTableColumn(headerLabel: 'Date', width: 100,
        cellBuilder: (_, o) => Text(o.date)),
    GoTableColumn(headerLabel: 'Note', flex: 1,
        cellBuilder: (_, o) => Text(o.note)),
  ],
)
```

- Fixed columns use `width`; long text columns use `flex`.
- The table is at least `Σ width + dividers + 8 + Σ flex × flexMinWidth`
  wide and scrolls horizontally below that.
- `pinned` columns (fixed width only) stay on the left while scrolling, set
  apart by a stronger divider (`GoTableDecoration.pinnedDividerColor`).

## Additional information

TODO: Tell users more about the package: where to find more information, how to
contribute to the package, how to file issues, what response they can expect
from the package authors, and more.
