import 'package:flutter/foundation.dart';
import 'package:go_table/src/models/go_table_column.dart';

/// Width of the divider drawn between two cells.
const double kGoTableDividerWidth = 1;

/// Width of the stronger divider between the pinned and the scrolling
/// columns.
const double kGoTablePinnedDividerWidth = 2;

/// Empty space after the last scrolling column, so the vertical scrollbar
/// does not cover it.
const double kGoTableTrailingPadding = 8;

/// Resolved column widths for one table width.
///
/// Computed once per layout by `GoTableContent` and shared by the header and
/// every row, so rows never redo the flex math and all rows line up.
@immutable
class GoTableLayout {
  const GoTableLayout._({
    required this.widths,
    required this.pinnedIndexes,
    required this.scrollIndexes,
    required this.pinnedWidth,
    required this.scrollContentWidth,
    required this.minTableWidth,
  });

  /// Computes the layout of [columns] for a table [availableWidth] wide.
  ///
  /// The table is at least `Σ width + dividers + trailing padding +
  /// Σ flex × flexMinWidth` wide: [flexMinWidth] is the narrowest width of
  /// one flex unit. When there is more room, the flex columns share the
  /// extra space by their flex. Pinned columns are dropped back into the
  /// scrolling part when they would take more than half of [availableWidth],
  /// so a narrow screen can still scroll to every column.
  factory GoTableLayout.compute({
    required List<GoTableColumn> columns,
    required double availableWidth,
    required double flexMinWidth,
  }) {
    final pinnedIndexes = <int>[];
    final scrollIndexes = <int>[];
    for (var i = 0; i < columns.length; i++) {
      (columns[i].pinned ? pinnedIndexes : scrollIndexes).add(i);
    }

    double pinnedWidth = 0;
    if (pinnedIndexes.isNotEmpty && scrollIndexes.isNotEmpty) {
      // One divider between two pinned cells, then the stronger one
      // separating the pinned part from the scrolling part.
      for (final i in pinnedIndexes) {
        pinnedWidth += columns[i].width! + kGoTableDividerWidth;
      }
      pinnedWidth += kGoTablePinnedDividerWidth - kGoTableDividerWidth;
      if (availableWidth.isFinite && pinnedWidth > availableWidth / 2) {
        pinnedWidth = 0;
      }
    }
    if (pinnedWidth == 0) {
      pinnedIndexes.clear();
      scrollIndexes
        ..clear()
        ..addAll(List.generate(columns.length, (i) => i));
    }

    double fixedScrollWidth = kGoTableTrailingPadding;
    var totalFlex = 0;
    for (final i in scrollIndexes) {
      final column = columns[i];
      if (column.width != null) {
        fixedScrollWidth += column.width!;
      } else {
        totalFlex += column.flex ?? 1;
      }
    }
    if (scrollIndexes.length > 1) {
      fixedScrollWidth += (scrollIndexes.length - 1) * kGoTableDividerWidth;
    }

    final scrollViewportWidth = availableWidth - pinnedWidth;
    final minFlexWidth = flexMinWidth * totalFlex;
    double flexWidth = 0;
    if (totalFlex > 0) {
      flexWidth = minFlexWidth;
      if (scrollViewportWidth.isFinite &&
          scrollViewportWidth - fixedScrollWidth > flexWidth) {
        flexWidth = scrollViewportWidth - fixedScrollWidth;
      }
    }

    final widths = List<double>.filled(columns.length, 0);
    for (var i = 0; i < columns.length; i++) {
      final column = columns[i];
      widths[i] = column.width ??
          (totalFlex == 0 ? 0 : flexWidth * (column.flex ?? 1) / totalFlex);
    }

    return GoTableLayout._(
      widths: List.unmodifiable(widths),
      pinnedIndexes: List.unmodifiable(pinnedIndexes),
      scrollIndexes: List.unmodifiable(scrollIndexes),
      pinnedWidth: pinnedWidth,
      scrollContentWidth: fixedScrollWidth + flexWidth,
      minTableWidth: pinnedWidth + fixedScrollWidth + minFlexWidth,
    );
  }

  /// Width of every column, by its index in the column list.
  final List<double> widths;

  /// Indexes of the columns shown in the pinned part, in display order.
  final List<int> pinnedIndexes;

  /// Indexes of the columns shown in the scrolling part, in display order.
  final List<int> scrollIndexes;

  /// Width of the pinned part, dividers included; 0 when nothing is pinned.
  final double pinnedWidth;

  /// Width of the scrolling part's content, trailing padding included.
  final double scrollContentWidth;

  /// Narrowest width at which the table shows without scrolling.
  final double minTableWidth;

  bool get hasPinned => pinnedIndexes.isNotEmpty;
}
