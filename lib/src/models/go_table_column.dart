import 'package:flutter/material.dart';

class GoTableColumn<T> {
  final String? headerLabel;
  final Widget? Function(BuildContext context)? header;

  /// Share of the flexible width this column takes. Mutually exclusive with
  /// [width].
  final int? flex;

  /// Fixed width of the column. Mutually exclusive with [flex].
  final double? width;

  /// Keeps the column on the left edge while the rest of the table scrolls
  /// horizontally. Pinned columns must use [width]; they are always shown in
  /// front of the scrolling columns, in their order in the column list.
  final bool pinned;

  final Widget Function(int rowIndex, T data) cellBuilder;

  GoTableColumn({
    this.headerLabel,
    this.header,
    this.flex,
    this.width,
    this.pinned = false,
    required this.cellBuilder,
  })  : assert(
          flex == null || width == null,
          'Cannot provide both flex and width.',
        ),
        assert(
          flex != null || width != null,
          'Must provide either flex or width.',
        ),
        assert(flex == null || flex > 0, 'flex must be positive.'),
        assert(width == null || width >= 0, 'width must not be negative.'),
        assert(!pinned || width != null, 'A pinned column must use width.');
}
