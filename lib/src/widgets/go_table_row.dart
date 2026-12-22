import 'package:flutter/material.dart';
import 'package:go_table/src/layout/go_table_layout.dart';
import 'package:go_table/src/models/go_table_actions.dart';
import 'package:go_table/src/models/go_table_column.dart';
import 'package:go_table/src/models/go_table_decoration.dart';
import 'package:go_table/src/widgets/go_table_split_row.dart';

class GoTableRow<T> extends StatelessWidget {
  const GoTableRow({
    super.key,
    required this.rowIndex,
    required this.index,
    required this.data,
    required this.columns,
    required this.layout,
    required this.scrollController,
    required this.decoration,
    this.actions,
  });

  final int rowIndex;
  final int index;
  final List<T> data;
  final List<GoTableColumn<T>> columns;
  final GoTableLayout layout;

  /// Horizontal controller shared by all rows (see `LinkedScrollGroup`).
  final ScrollController scrollController;
  final GoTableDecoration decoration;
  final GoTableActions<T>? actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: actions?.onRowTap != null
              ? () => actions?.onRowTap?.call(data[index])
              : null,
          child: ColoredBox(
            color: decoration.rowBackgroundColor(index),
            child: GoTableSplitRow(
              layout: layout,
              controller: scrollController,
              pinnedDividerColor: decoration.pinnedDividerColor,
              cellBuilder: (columnIndex) => _GoTableCell(
                rowData: data[index],
                column: columns[columnIndex],
                rowIndex: index,
                columnIndex: columnIndex,
                actions: actions,
                decoration: decoration,
              ),
            ),
          ),
        ),
        Divider(
          height: 1,
          color: decoration.dividerColor,
        ),
      ],
    );
  }
}

class _GoTableCell<T> extends StatefulWidget {
  const _GoTableCell({
    super.key,
    required this.rowData,
    required this.column,
    required this.rowIndex,
    required this.columnIndex,
    required this.actions,
    required this.decoration,
  });

  final T rowData;
  final GoTableColumn<T> column;
  final int rowIndex;
  final int columnIndex;
  final GoTableActions<T>? actions;
  final GoTableDecoration decoration;

  @override
  State<_GoTableCell<T>> createState() => _GoTableCellState<T>();
}

class _GoTableCellState<T> extends State<_GoTableCell<T>> {
  bool _isFocused = false;

  /// Scrolls the table (both axes) so the focused cell is visible, e.g. when
  /// tabbing to the first cell of the next row while scrolled horizontally.
  void _revealCell() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // keepVisibleAtEnd only scrolls forward and keepVisibleAtStart only
      // backward, so apply both to follow focus in either direction.
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 150),
          alignmentPolicy: policy,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      onFocusChange: (isFocused) {
        setState(() => _isFocused = isFocused);
        if (isFocused) _revealCell();
      },
      onKeyEvent: (node, event) {
        final result = widget.actions?.onCellKeyEvent?.call(
          widget.rowIndex,
          widget.columnIndex,
          widget.rowData,
          event,
        );
        return result ?? KeyEventResult.ignored;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          border: Border.all(
            color:
                _isFocused ? widget.decoration.focusColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: widget.column.cellBuilder(widget.rowIndex, widget.rowData),
        ),
      ),
    );
  }
}
