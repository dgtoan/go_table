import 'package:flutter/material.dart';
import 'package:go_table/src/extensions/widget_list_separator.dart';
import 'package:go_table/src/layout/go_table_layout.dart';
import 'package:go_table/src/models/go_table_decoration.dart';

/// One table line (the header or a data row): the pinned cells, then the
/// other cells in a horizontal scrollable linked to every other line.
///
/// The whole line sits in one [IntrinsicHeight], so pinned and scrolling
/// cells always share the height of the tallest cell.
class GoTableSplitRow extends StatelessWidget {
  const GoTableSplitRow({
    super.key,
    required this.layout,
    required this.controller,
    required this.cellBuilder,
    this.pinnedDividerColor,
  });

  final GoTableLayout layout;
  final ScrollController controller;

  /// Builds the cell of the column at this index of the column list.
  final Widget Function(int columnIndex) cellBuilder;

  /// Color of the divider after the pinned cells; see
  /// [GoTableDecoration.pinnedDividerColor].
  final Color? pinnedDividerColor;

  List<Widget> _cells(List<int> indexes) => [
        for (final i in indexes)
          SizedBox(width: layout.widths[i], child: cellBuilder(i)),
      ].separatedBy(
        const VerticalDivider(width: kGoTableDividerWidth),
      );

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        children: [
          if (layout.hasPinned) ...[
            ..._cells(layout.pinnedIndexes),
            VerticalDivider(
              width: kGoTablePinnedDividerWidth,
              thickness: kGoTablePinnedDividerWidth,
              color:
                  pinnedDividerColor ?? Theme.of(context).colorScheme.outline,
            ),
          ],
          Expanded(
            // A horizontal scroll repaints only the scrolling part of each
            // row (one clip over the cached cells below), not the row's
            // pinned cells, background and ink.
            child: RepaintBoundary(
              child: SingleChildScrollView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                // Scrolling only moves this layer: without the boundary every
                // visible row would repaint all its cells on each frame.
                child: RepaintBoundary(
                  child: SizedBox(
                    width: layout.scrollContentWidth,
                    child: Row(children: _cells(layout.scrollIndexes)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
