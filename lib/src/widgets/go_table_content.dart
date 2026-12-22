import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_table/src/layout/go_table_layout.dart';
import 'package:go_table/src/models/go_table_actions.dart';
import 'package:go_table/src/models/go_table_column.dart';
import 'package:go_table/src/models/go_table_decoration.dart';
import 'package:go_table/src/widgets/go_table_row.dart';
import 'package:go_table/src/widgets/go_table_split_row.dart';
import 'package:go_table/src/widgets/linked_scroll_group.dart';

class GoTableContent<T> extends StatefulWidget {
  const GoTableContent({
    super.key,
    required this.data,
    required this.flexMinWidth,
    required this.columns,
    this.actions,
    required this.baseRowIndex,
    required this.decoration,
  });

  final List<T> data;
  final double flexMinWidth;
  final List<GoTableColumn<T>> columns;
  final GoTableActions<T>? actions;
  final int baseRowIndex;
  final GoTableDecoration decoration;

  @override
  State<GoTableContent<T>> createState() => _GoTableContentState<T>();
}

class _GoTableContentState<T> extends State<GoTableContent<T>> {
  final ScrollController _verticalScrollController = ScrollController();
  final LinkedScrollGroup _horizontalGroup = LinkedScrollGroup();

  /// Used by the header only.
  late final ScrollController _headerScrollController =
      _horizontalGroup.newController();

  /// Used by the empty scrollable under the scrolling columns that carries
  /// the horizontal scrollbar, so the scrollbar has exactly one position to
  /// drag and its track spans the scrolling part only.
  late final ScrollController _scrollbarScrollController =
      _horizontalGroup.newController(notifies: true);

  /// Shared by every data row.
  late final ScrollController _rowsScrollController =
      _horizontalGroup.newController();

  @override
  void dispose() {
    _verticalScrollController.dispose();
    _headerScrollController.dispose();
    _rowsScrollController.dispose();
    _scrollbarScrollController.dispose();
    super.dispose();
  }

  bool _isOwnNotification(
    ScrollNotification notification,
    ScrollController controller,
  ) =>
      controller.hasClients &&
      notification.context == controller.position.context.notificationContext;

  Widget _buildHeaderCell(BuildContext context, int columnIndex) {
    final column = widget.columns[columnIndex];
    return column.header?.call(context) ??
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            column.headerLabel ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final showScrollbar = kIsWeb ? true : false;
    return Scrollbar(
      controller: _verticalScrollController,
      thumbVisibility: showScrollbar,
      trackVisibility: showScrollbar,
      notificationPredicate: (notification) =>
          _isOwnNotification(notification, _verticalScrollController),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = GoTableLayout.compute(
            columns: widget.columns,
            availableWidth: constraints.maxWidth,
            flexMinWidth: widget.flexMinWidth,
          );
          return ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(scrollbars: false),
            child: Column(
              children: [
                ColoredBox(
                  color: widget.decoration.headerBackgroundColor ??
                      Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  child: GoTableSplitRow(
                    layout: layout,
                    controller: _headerScrollController,
                    pinnedDividerColor: widget.decoration.pinnedDividerColor,
                    cellBuilder: (columnIndex) =>
                        _buildHeaderCell(context, columnIndex),
                  ),
                ),
                const Divider(height: 2),
                if (widget.data.isEmpty)
                  Expanded(child: widget.decoration.emptyWidget)
                else
                  Expanded(
                    child: ListView.builder(
                      controller: _verticalScrollController,
                      itemCount: widget.data.length,
                      itemBuilder: (context, index) {
                        final rowIndex = widget.baseRowIndex + index;
                        return GoTableRow<T>(
                          rowIndex: rowIndex,
                          index: index,
                          data: widget.data,
                          columns: widget.columns,
                          layout: layout,
                          scrollController: _rowsScrollController,
                          decoration: widget.decoration,
                          actions: widget.actions,
                        );
                      },
                    ),
                  ),
                // The horizontal scrollbar sits under the scrolling columns
                // only. Its scrollable is as wide as their viewport, so the
                // track starts after the pinned columns and still ends at the
                // right edge of the table.
                SizedBox(
                  height: _kHorizontalScrollbarHeight,
                  child: Row(
                    children: [
                      SizedBox(width: layout.pinnedWidth),
                      Expanded(
                        child: Scrollbar(
                          controller: _scrollbarScrollController,
                          thumbVisibility: showScrollbar,
                          trackVisibility: showScrollbar,
                          notificationPredicate: (notification) =>
                              _isOwnNotification(
                            notification,
                            _scrollbarScrollController,
                          ),
                          child: SingleChildScrollView(
                            controller: _scrollbarScrollController,
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: layout.scrollContentWidth,
                              height: _kHorizontalScrollbarHeight,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Height of the strip under the rows that carries the horizontal scrollbar.
const double _kHorizontalScrollbarHeight = 8;
